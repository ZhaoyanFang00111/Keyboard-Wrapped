use std::{
    cell::RefCell,
    collections::BTreeMap,
    env,
    fs::{self, File},
    io::{self, Write},
    path::{Path, PathBuf},
    time::{Duration, Instant},
};

extern "C" {
    fn today() -> u32;
    fn monitor() -> i32;
    fn umask(mask: u16) -> u16;
}
type Counts = [u64; 128];
type Days = BTreeMap<u32, Counts>;

fn read_day(path: &Path) -> io::Result<Counts> {
    let mut counts = [0; 128];
    let bytes = fs::read(path)?;
    if bytes.len() != 1024 {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            format!("Invalid counts in {}", path.display()),
        ));
    }
    for (slot, b) in counts.iter_mut().zip(bytes.chunks_exact(8)) {
        *slot = u64::from_le_bytes(b.try_into().unwrap());
    }
    Ok(counts)
}

struct Recorder {
    dir: PathBuf,
    pending: Days,
    last: Instant,
}
impl Recorder {
    fn press(&mut self, date: u32, code: u32) {
        if code < 128 {
            self.pending.entry(date).or_insert([0; 128])[code as usize] += 1;
        }
    }
    fn save(&mut self) -> io::Result<()> {
        while let Some((&date, delta)) = self.pending.first_key_value() {
            let path = self.dir.join(format!("{date}.bin"));
            let mut counts = match read_day(&path) {
                Ok(c) => c,
                Err(e) if e.kind() == io::ErrorKind::NotFound => [0; 128],
                Err(e) => return Err(e),
            };
            let mut bytes = Vec::with_capacity(1024);
            for (c, d) in counts.iter_mut().zip(delta) {
                bytes.extend(
                    c.checked_add(*d)
                        .ok_or(io::ErrorKind::InvalidData)?
                        .to_le_bytes(),
                );
            }
            let tmp = self.dir.join(".pending");
            fs::write(&tmp, bytes)?;
            fs::rename(tmp, path)?;
            self.pending.remove(&date);
        }
        Ok(())
    }
}
thread_local! {
    static REC:RefCell<Option<Recorder>>=const {RefCell::new(None)};
}
// The event tap and flush callbacks run on the same run loop.
#[no_mangle]
extern "C" fn count_key(code: u32) {
    REC.with_borrow_mut(|r| r.as_mut().unwrap().press(unsafe { today() }, code));
}
#[no_mangle]
extern "C" fn flush_counts() {
    REC.with_borrow_mut(|r| {
        let r = r.as_mut().unwrap();
        if r.last.elapsed() >= Duration::from_secs(60) {
            r.last = Instant::now();
            if let Err(e) = r.save() {
                eprintln!("Save failed, retrying in a minute: {e}")
            }
        }
    });
}

fn record(dir: PathBuf) -> Result<(), Box<dyn std::error::Error>> {
    fs::create_dir_all(&dir)?;
    let lock = File::create(dir.join(".lock"))?;
    lock.try_lock()
        .map_err(|_| "Cannot lock counts. Is another recorder running?")?;
    REC.with_borrow_mut(|r| {
        *r = Some(Recorder {
            dir,
            pending: Days::new(),
            last: Instant::now(),
        })
    });
    eprintln!("Starting Keyboard Wrapped. Press Ctrl+C to save and stop.");
    if unsafe { monitor() } != 0 {
        return Err("Cannot listen. Enable Input Monitoring in System Settings → Privacy & Security for the recorder or terminal, then restart it.".into());
    }
    REC.with_borrow_mut(|r| r.take().unwrap().save())?;
    Ok(())
}

fn load(dir: &Path, year: u32, demo: bool) -> io::Result<Days> {
    let mut days = Days::new();
    let mut seed = 72u32;
    for month in 1..=12 {
        let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
        let length = match month {
            2 => 28 + u32::from(leap),
            4 | 6 | 9 | 11 => 30,
            _ => 31,
        };
        for day in 1..=length {
            let date = year * 10000 + month * 100 + day;
            if demo {
                seed = seed.wrapping_mul(1664525).wrapping_add(1013904223);
                if seed % 8 == 0 {
                    continue;
                }
                let scale = seed % 170 + 4;
                let mut counts = [0; 128];
                for (i, count) in counts.iter_mut().enumerate().take(64) {
                    *count = u64::from(scale)
                        * match i {
                            49 => 11,
                            14 => 8,
                            17 => 7,
                            0 | 1 | 34 => 6,
                            55 => 4,
                            53 => 1,
                            _ => i as u64 * 17 % 13 + 1,
                        }
                        / match i {
                            49 | 14 | 17 | 0 | 1 | 34 | 55 | 53 => 1,
                            _ => 4,
                        };
                }
                days.insert(date, counts);
            } else {
                match read_day(&dir.join(format!("{date}.bin"))) {
                    Ok(c) => {
                        days.insert(date, c);
                    }
                    Err(e) if e.kind() == io::ErrorKind::NotFound => {}
                    Err(e) => return Err(e),
                }
            }
        }
    }
    Ok(days)
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    unsafe {
        umask(0o077);
    }
    let dir = PathBuf::from(env::var_os("HOME").ok_or("Missing HOME")?)
        .join("Library/Application Support/Keyboard Wrapped");
    let mut args = env::args().skip(1);
    let cmd = args.next().unwrap_or_default();
    match cmd.as_str() {
        "record" if args.len() == 0 => record(dir),
        "report" | "demo" if args.len() <= 2 => {
            let year = args
                .next()
                .map(|s| s.parse())
                .transpose()?
                .unwrap_or(unsafe { today() } / 10000);
            let travel = args
                .next()
                .map(|s| s.parse())
                .transpose()?
                .unwrap_or(1.0f64);
            if !(1000..=9999).contains(&year) || !(0.01..=100.).contains(&travel) {
                return Err("Expected a four-digit year and travel in mm (0.01–100)".into());
            }
            let demo = cmd == "demo";
            let days = load(&dir, year, demo)?;
            if days.is_empty() {
                return Err("No saved counts for this year. Run record first and wait a minute or stop with Ctrl+C.".into());
            }
            let mut keys = [0u64; 128];
            let mut totals = Vec::new();
            for (date, counts) in days {
                for (k, n) in keys.iter_mut().zip(counts) {
                    *k += n;
                }
                totals.push((date, counts.iter().sum::<u64>()));
            }
            let daily = totals
                .iter()
                .map(|(d, n)| format!("[{d},{n}]"))
                .collect::<Vec<_>>()
                .join(",");
            let html = include_str!("report.html").replace(
                "/*DATA*/",
                &format!(
                    "const year={year},mm={travel},demo={demo},keys={keys:?},daily=[{daily}];"
                ),
            );
            let name = format!(
                "keyboard-wrapped-{year}{}.html",
                if demo { "-demo" } else { "" }
            );
            File::create(&name)?.write_all(html.as_bytes())?;
            println!("{name}");
            Ok(())
        }
        _ => {
            eprintln!("keyboard-wrapped record | report [YEAR [MM]] | demo [YEAR [MM]]");
            Ok(())
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    extern "C" {
        fn modifier_down(code: i32, flags: u64) -> i32;
    }

    #[test]
    fn releases_while_other_side_is_held_are_ignored() {
        unsafe {
            for (left, right, l, r) in [
                (55, 54, 8, 16),
                (59, 62, 1, 8192),
                (58, 61, 32, 64),
                (56, 60, 2, 4),
            ] {
                assert_eq!(modifier_down(left, l | r), 1);
                assert_eq!(modifier_down(right, l | r), 1);
                assert_eq!(modifier_down(left, r), 0);
                assert_eq!(modifier_down(right, l), 0);
            }
        }
    }

    #[test]
    fn midnight_restart_and_failed_save() -> io::Result<()> {
        let dir = env::temp_dir().join(format!("wrapped-{}", std::process::id()));
        fs::create_dir(&dir)?;
        let new = || Recorder {
            dir: dir.clone(),
            pending: Days::new(),
            last: Instant::now(),
        };
        let mut r = new();
        r.press(20231231, 55);
        r.press(20240101, 53);
        r.press(20240101, 128);
        r.save()?;
        let mut r = new();
        r.press(20240101, 53);
        r.save()?;
        r.save()?;
        assert_eq!(load(&dir, 2023, false)?[&20231231][55], 1);
        let year = load(&dir, 2024, false)?;
        assert_eq!(year.len(), 1);
        assert_eq!(year[&20240101][53], 2);
        let path = dir.join("20240229.bin");
        fs::write(&path, [1])?;
        r.press(20240229, 0);
        assert!(r.save().is_err());
        assert_eq!(fs::read(&path)?, [1]);
        assert_eq!(r.pending[&20240229][0], 1);
        fs::remove_dir_all(dir)
    }
}
