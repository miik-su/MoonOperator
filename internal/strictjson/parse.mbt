///|
priv suberror DepthExceeded

///|
pub fn parse(input : String, max_depth~ : Int32 = 128) -> Json raise {
  let mut depth = 0
  let mut quoted = false
  let mut escaped = false
  for ch in input {
    if quoted {
      if escaped {
        escaped = false
      } else if ch == '\\' {
        escaped = true
      } else if ch == '"' {
        quoted = false
      }
    } else {
      match ch {
        '"' => quoted = true
        '[' | '{' => {
          depth += 1
          if depth > max_depth {
            raise DepthExceeded
          }
        }
        ']' | '}' => {
          depth -= 1
          if depth < 0 {
            break
          }
        }
        _ => ()
      }
    }
  }
  @json.parse(input, reject_duplicate_keys=true)
}
