import std;
import fs_copy from "..";
import os;
fn main() {
    tree();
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
fn tree() {
    let base = str("tree-", random_seed());
    let src = str(base, "/source"); let dest = str(base, "/dest"); let sub = str(src, "/nested");
    assert(make_dir(base) && make_dir(src) && make_dir(sub));
    let a = str(src, "/a.conf"); let b = str(sub, "/b.conf"); let link = str(sub, "/link");
    var data = str(""); for i in 524291 { data.push(i as! u8); }
    assert(write_file(a, "") && write_file(b, data) && chmod(b, 384) && utimes(b, 951782400));
    var policy = fs_copy::Limits { bytes: 524291, entries: 4, depth: 2, .. };
    var receipt = fs_copy::Receipt { bytes: 17, .. };
    assert(fs_copy::copy_tree(src, src, "self", policy, receipt) == 2 && fs_copy::copy_tree(src, sub, "inside", policy, receipt) == 2);
    assert(symlink("b.conf", link) && fs_copy::copy_tree(src, base, "dest", policy, receipt) != 0);
    assert(delete_file(link) && !is_dir(dest) && receipt.bytes == 17);
    policy.bytes -= 1;
    assert(fs_copy::copy_tree(src, base, "dest", policy, receipt) == 3 && !is_dir(dest));
    var listing = str(""); assert(list_dir(base, listing) && listing[..] == "source\n");
    policy.bytes += 1;
    assert(fs_copy::copy_tree(src, base, "dest", policy, receipt) == 0);
    assert(receipt.dirs == 2 && receipt.files == 2 && receipt.bytes == 524291);
    let copy = str(dest, "/nested/b.conf"); var actual = str("");
    assert(stat_mode(copy, false) == 384 && stat_mtime(copy, false) == 951782400 && read_file(copy, actual) && actual[..] == data[..]);
    assert(write_file(b, "changed") && fs_copy::copy_tree(src, base, "dest", policy, receipt) == 2 && stat_size(copy, false) == 524291);
    assert(delete_file(copy) && delete_file(str(dest, "/a.conf")) && delete_dir(str(dest, "/nested")) && delete_dir(dest));
    assert(delete_file(a) && delete_file(b) && delete_dir(sub) && delete_dir(src) && delete_dir(base));
}
