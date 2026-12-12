namespace fs_copy;
import std;
import os;
fn copy_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "copied"; } if rc == 1 { return "unchanged"; } if rc == 2 { return "invalid entry"; } if rc == 3 { return "size limit"; } return "filesystem failure"; }
fn component(name: const u8[:]) -> bool { return name.len > 0 && name != "." && name != ".." && !contains(name, 0) && !contains(name, 47); }
// Compare the exact bytes before atomic replacement. The budget is per file.
fn copy_changed(source_root: const u8[:], source: const u8[:], dest_root: const u8[:], dest: const u8[:], limit: i64) -> i64 {
    if !component(source) || !component(dest) || contains(source_root, 0) || contains(dest_root, 0) || stat_kind(source_root, false) != 2 || stat_kind(dest_root, false) != 2 { return 2; }
    let src = str(source_root, "/", source); let dst = str(dest_root, "/", dest);
    let kind = stat_kind(dst, false); if stat_kind(src, false) != 1 || (kind != 0 && kind != 1) { return 2; }
    let size = stat_size(src, false); if size < 0 { return 4; } if size > limit || size > 67108864 { return 3; }
    var data = str(""); if !read_file(src, data) || data.len != size { return 4; }
    if kind == 1 && stat_size(dst, false) == size {
        var previous = str(""); if !read_file(dst, previous) { return 4; }
        if previous[..] == data[..] { return 1; }
    }
    if !write_file_atomic(dst, data) { return 4; } return 0;
}
