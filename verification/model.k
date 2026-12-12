import std;
import fs_copy from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import os;
fn main() {
    let dir = str("check-", random_seed()); let a = str(dir, "/a"); let b = str(dir, "/b"); assert(make_dir(dir));
    let words = ["", "x", "y", "a\x00", "中"]; let sizes = [0, 1, 1, 2, 3]; var k = 0;
    for i in 5 { for j in 6 { for cap in 5 {
        assert(write_file(a, words[i])); if j < 5 { assert(write_file(b, words[j])); }
        let rc = fs_copy::copy_changed(dir, "a", dir, "b", cap - 1); let want = cap > sizes[i];
        var out = str(""); let exists = read_file(b, out); var ok = false;
        if want { ok = exists && out[..] == words[i] && rc == (if i == j { 1 } else { 0 }); }
        else { ok = rc == 3 && (if j == 5 { !exists } else { exists && out[..] == words[j] }); }
        var original = str(""); law(k, want, rc == 0 || rc == 1, ok && read_file(a, original) && original[..] == words[i]); k += 1;
        if exists { delete_file(b); }
    } } }
    assert(delete_file(a) && delete_dir(dir));
    for mode in 2 { for db in 4 { for cap in 4 { for entry in 3 { for level in 2 {
        tree_law(k, mode, db, cap, entry, level); k += 1;
    } } } } }
}
fn tree_law(k: i64, mode: i64, db: i64, cap: i64, entry: i64, level: i64) {
    let root = str("tree-check-", random_seed()); let src = str(root, "/src");
    let member = str(src, "/member"); let snap = str(member, "/snap"); let data = str(snap, "/db");
    let other = str(src, "/ignored"); let target = str(root, "/new");
    assert(make_dir(root) && make_dir(src) && make_dir(member) && make_dir(snap) && write_file(other, "xy"));
    if db == 1 { assert(write_file(data, "")); }
    if db == 2 { assert(write_file(data, "abc")); }
    if db == 3 { assert(symlink("../../ignored", data)); }
    let policy = fs_copy::Limits { bytes: cap + 2, entries: entry + 3, depth: level + 2, etcd: mode == 1, .. };
    var r = fs_copy::Receipt { files: 9, dirs: 8, bytes: 7 };
    let rc = fs_copy::copy_tree(src, root, "new", policy, r);
    let files = if mode == 1 || db == 0 { 1 } else { 2 };
    let bytes = if mode == 1 { 3 } else if db == 2 { 5 } else { 2 };
    let want = if mode == 1 { db == 2 && cap >= 1 && entry >= 1 && level == 1 } else { db != 3 && (db == 0 || level == 1) && entry >= files && cap + 2 >= bytes };
    var listing = str(""); assert(list_dir(root, listing));
    var post = listing[..] == "src\n" && r.files == 9 && r.dirs == 8 && r.bytes == 7;
    if rc == 0 {
        let dir = str(target, "/member/snap"); let dst = str(dir, "/db"); let extra = str(target, "/ignored");
        post = listing[..] == "new\nsrc\n" && r.files == files && r.bytes == bytes && r.dirs == 3 && is_dir(dir);
        var copied = str("");
        if db == 0 { post = post && !file_exists(dst); }
        else { post = post && read_file(dst, copied) && copied[..] == (if db == 1 { "" } else { "abc" }); }
        if mode == 1 { post = post && !file_exists(extra); }
        else { copied.clear(); post = post && read_file(extra, copied) && copied[..] == "xy"; }
        if file_exists(dst) { assert(delete_file(dst)); }
        if file_exists(extra) { assert(delete_file(extra)); }
        assert(delete_dir(dir) && delete_dir(str(target, "/member")) && delete_dir(target));
    }
    var check = str(""); post = post && read_file(other, check) && check[..] == "xy";
    law(k, want, rc == 0, post);
    if db != 0 { assert(delete_file(data)); }
    assert(delete_file(other) && delete_dir(snap) && delete_dir(member) && delete_dir(src) && delete_dir(root));
}
