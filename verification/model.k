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
}
