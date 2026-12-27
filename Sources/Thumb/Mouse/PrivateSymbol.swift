import Foundation

/// Looks up a macOS function that has no public header. Always handle nil: a macOS update may remove it.
func privateSymbol(_ name: String) -> UnsafeMutableRawPointer? {
    dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) // RTLD_DEFAULT
}
