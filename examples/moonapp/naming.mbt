///|
fn lower(c : Char) -> Bool {
  c >= 'a' && c <= 'z'
}

///|
fn name_alnum(c : Char) -> Bool {
  lower(c) || (c >= '0' && c <= '9')
}

///|
fn valid_name_segment(value : String) -> Bool {
  !value.is_empty() &&
  name_alnum(value.get_char(0).unwrap()) &&
  name_alnum(value.get_char(value.length() - 1).unwrap()) &&
  value.all(c => name_alnum(c) || c == '-')
}

///|
fn valid_app_name(name : String) -> Bool {
  name.length() <= 253 &&
  name.split(".").all(segment => valid_name_segment(segment.to_owned()))
}

///|
fn service_name(ns : String, name : String) -> String {
  if name.length() <= 63 &&
    valid_name_segment(name) &&
    lower(name.get_char(0).unwrap()) {
    return name
  }
  // FNV-1a 64 over ASCII Kubernetes names with an unambiguous separator.
  // Reconciliation checks owner UID before writing to the resulting name.
  let mut digest = 14695981039346656037UL
  for c in ns + "/" + name {
    digest = (digest ^ c.to_int().to_uint64()) * 1099511628211UL
  }
  let hex = "0000000000000000" + digest.to_string(radix=16)
  let suffix = hex[hex.length() - 16:].to_owned()
  let readable = name[:if name.length() > 43 { 43 } else { name.length() }].to_owned()
  "mo-" + readable.replace_all(old=".", new="-") + "-" + suffix
}
