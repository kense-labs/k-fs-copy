namespace fs_copy;
import std;
import os;
fn copy_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "copied"; } if rc == 1 { return "unchanged"; } if rc == 2 { return "invalid entry"; } if rc == 3 { return "size limit"; } if rc == 5 { return "staging cleanup failed"; } return "filesystem failure"; }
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

// Publish a fresh directory, never merge into a preexisting tree. The
// caller owns both parents and serializes changes to the source and target.
struct Limits {
    bytes: i64  = 1073741824, entries: i64 = 4096, depth: i64 = 32,
    etcd:  bool = false, times: bool = true,
}
struct Receipt { files: i64 = 0, dirs: i64 = 0, bytes: i64 = 0 }
fn leaf(src: const u8[:], dst: const u8[:], size: i64) -> bool {
    if !write_file(dst, "") || !chmod(dst, 384) { return false; }
    var count = 0; var data = str(""); var ok = true;
    let opened = with_read_file(src) {
        while count < size {
            data.clear();
            let wanted = min(262144, size - count);
            while data.len < wanted {
                let n = it(data, wanted - data.len);
                if n <= 0 { ok = false; break; }
            }
            if !ok || !append_file(dst, data) { ok = false; break; }
            count += data.len;
        }
        if ok && it(data, 1) != 0 { ok = false; }
    };
    return opened && ok && count == size && stat_size(dst, false) == size;
}
recursive fn populate(src: const u8[:], dst: const u8[:], depth: i64, limits: const Limits&, r: Receipt&) -> i64 {
    if depth > limits.depth || r.dirs + r.files >= limits.entries { return 3; }
    let kind = stat_kind(src, false);
    if kind != 1 && kind != 2 { return 2; }
    if limits.etcd && ((depth == 3) != (kind == 1)) { return 2; }
    let mode = stat_mode(src, false); let stamp = stat_mtime(src, false);
    if mode < 0 || mode > 511 || (limits.times && stamp < 0) { return 2; }
    if kind == 1 {
        let size = stat_size(src, false);
        if size < 0 { return 4; }
        if limits.etcd && size == 0 { return 2; }
        if size > limits.bytes - r.bytes { return 3; }
        if !leaf(src, dst, size) || stat_size(src, false) != size { return 4; }
        r.bytes += size; r.files += 1;
    } else {
        if !make_dir(dst) || !chmod(dst, 448) { return 4; }
        r.dirs += 1;
        var names: u8[..32768] = "";
        if limits.etcd {
            let chain = ["member\n", "snap\n", "db\n"]; names = chain[depth];
        } else {
            var tmp = str(""); if !list_dir(src, tmp) { return 4; }
            if tmp.len > 32768 { return 3; } names = tmp[..];
        }
        var pos = 0; var found = false;
        for i in names.len {
            if names[i] != 10 { continue; }
            let name = names[pos..i]; pos = i + 1;
            if !component(name) { return 2; }
            found = true;
            var a: u8[..4095] = ""; var b: u8[..4095] = "";
            {
                let x = str(src, "/", name); let y = str(dst, "/", name);
                if x.len > 4095 || y.len > 4095 { return 3; }
                a = x[..]; b = y[..];
            }
            if stat_kind(b, false) != 0 { return 2; }
            let rc = populate(a, b, depth + 1, limits, r);
            if rc != 0 { return rc; }
        }
        if limits.etcd && !found { return 2; }
    }
    if stat_kind(src, false) != kind || stat_mode(src, false) != mode || stat_mtime(src, false) != stamp { return 4; }
    if limits.times && !utimes(dst, stamp) { return 4; }
    if !chmod(dst, mode) { return 4; }
    return 0;
}
// Called only for a private, unpublished staging directory.
recursive fn discard_stage(path: const u8[:], depth: i64) -> bool {
    if depth > 64 || stat_kind(path, false) != 2 || !chmod(path, 448) { return false; }
    var names: u8[..32768] = ""; { var tmp = str(""); if !list_dir(path, tmp) || tmp.len > 32768 { return false; } names = tmp[..]; }
    var pos = 0;
    for i in names.len {
        if names[i] != 10 { continue; }
        let name = names[pos..i]; pos = i + 1;
        if !component(name) { return false; }
        var child: u8[..4095] = ""; { let tmp = str(path, "/", name); if tmp.len > 4095 { return false; } child = tmp[..]; }
        if stat_kind(child, false) == 2 { if !discard_stage(child, depth + 1) { return false; } }
        else if !delete_file(child) { return false; }
    }
    return delete_dir(path);
}
fn copy_tree(source: const u8[:], parent: const u8[:], name: const u8[:], limits: const Limits&, out: Receipt&) -> i64 {
    if !component(name) || contains(name, 10) || contains(source, 0) || contains(parent, 0) || stat_kind(source, false) != 2 || stat_kind(parent, false) != 2 { return 2; }
    if limits.bytes < 0 || limits.entries < 1 || limits.entries > 1000000 || limits.depth < 0 || limits.depth > 64 { return 3; }
    let dest = str(parent, "/", name);
    var src = str(""); var base = str("");
    if stat_kind(dest, false) != 0 || !realpath(source, src) || !realpath(parent, base) || src[..] == "/" || base[..] == src[..] || starts_with(base, str(src, "/")) { return 2; }
    let stage = str(parent, "/.k-copy-", random_seed(), "-", random_seed());
    if stat_kind(stage, false) != 0 { return 4; }
    var r = Receipt { .. };
    let rc = populate(source, stage, 0, limits, r);
    if rc != 0 || stat_kind(dest, false) != 0 || !rename_file(stage, dest) {
        if stat_kind(stage, false) != 0 && !discard_stage(stage, 0) { return 5; }
        return if rc != 0 { rc } else { 4 };
    }
    out = r; return 0;
}
