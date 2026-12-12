import std;
import fs_copy from "..";
import os;
fn main() {
    let dir = str("copy-", random_seed()); let a = str(dir, "/a"); let b = str(dir, "/b"); let c = str(dir, "/c");
    assert(make_dir(dir) && write_file(a, "") && fs_copy::copy_changed(dir, "a", dir, "b", 0) == 0 && stat_size(b, false) == 0);
    assert(utimes(b, 951782400) && fs_copy::copy_changed(dir, "a", dir, "b", 0) == 1 && stat_mtime(b, false) == 951782400);
    assert(symlink("b", c) && fs_copy::copy_changed(dir, "a", dir, "c", 16) == 2 && fs_copy::copy_changed(dir, "c", dir, "a", 16) == 2 && delete_file(c));
    assert(write_file(a, "中\x00") && fs_copy::copy_diagnostic(fs_copy::copy_changed(dir, "a", dir, "b", 3)) == "size limit" && stat_size(b, false) == 0);
    if getuid() != 0 { assert(chmod(dir, 365)); let rc = fs_copy::copy_changed(dir, "a", dir, "b", 4); assert(chmod(dir, 448) && rc == 4 && stat_size(b, false) == 0); }
    assert(fs_copy::copy_changed(dir, "a", dir, "b", 4) == 0 && fs_copy::copy_changed(dir, "a", dir, "c", 4) == 0);
    var out = str(""); assert(read_file(c, out) && out[..] == "中\x00");
    assert(delete_file(a) && delete_file(b) && delete_file(c) && delete_dir(dir));
    print("E2E OK");
}
