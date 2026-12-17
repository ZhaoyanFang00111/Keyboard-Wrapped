fn main() {
    let obj = format!("{}/monitor.o", std::env::var("OUT_DIR").unwrap());
    assert!(std::process::Command::new("clang")
        .args(["-Wall", "-O2", "-c", "src/monitor.c", "-o", &obj])
        .status()
        .unwrap()
        .success());
    println!("cargo:rerun-if-changed=src/monitor.c");
    println!("cargo:rustc-link-arg={obj}");
    println!("cargo:rustc-link-lib=framework=CoreGraphics");
    println!("cargo:rustc-link-lib=framework=CoreFoundation");
}
