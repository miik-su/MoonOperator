///|
priv struct ScanFrame {
  value : Json
  mut key : String?
}

///|
priv struct ConfigScan {
  stack : Array[ScanFrame]
  mut nodes : Int32
  mut invalid : Bool
  mut root : Json?
  mut documents : Int32
}

///|
/// Match yaml 0.0.8 plain scalar resolution for the restricted config tree.
/// Quoted scalars bypass inference. Non-finite numbers are unsupported.
fn plain_scalar(value : String) -> Json? {
  match value {
    "" | "~" | "null" => Some(Json::null())
    "true" | "True" | "TRUE" => Some(Json::boolean(true))
    "false" | "False" | "FALSE" => Some(Json::boolean(false))
    ".inf"
    | ".Inf"
    | ".INF"
    | "+.inf"
    | "+.Inf"
    | "+.INF"
    | "-.inf"
    | "-.Inf"
    | "-.INF"
    | ".nan"
    | ".NaN"
    | ".NAN" => None
    _ =>
      if value.iter().any(c => c.is_ascii_digit()) {
        let integer = @string.parse_int64(value) catch {
          _ => {
            let n = @string.parse_double(value) catch {
              _ => return Some(Json::string(value))
            }
            return if n.is_inf() || n.is_nan() {
              None
            } else {
              Some(Json::number(n))
            }
          }
        }
        Some(Json::number(integer.to_double()))
      } else {
        Some(Json::string(value))
      }
  }
}

///|
/// Restrict kubeconfig YAML to a bounded JSON-compatible tree: no aliases,
/// anchors, custom tags, complex keys or duplicate mapping keys.
impl @yaml.MarkedEventReceiver for ConfigScan with fn on_event(
  self,
  event,
  _marker,
) {
  self.nodes += 1
  if self.invalid || self.nodes > 65536 {
    self.invalid = true
    return
  }
  match event {
    DocumentStart => {
      self.documents += 1
      if self.documents > 1 {
        self.invalid = true
      }
    }
    Alias(..) => self.invalid = true
    Scalar(value~, id~, tag~, style~) =>
      if id != 0 || tag is Some(_) {
        self.invalid = true
      } else if !(style is Plain) {
        self.consume(Json::string(value))
      } else if plain_scalar(value) is Some(node) {
        self.consume(node)
      } else {
        self.invalid = true
      }
    MappingStart(id~, tag~) | SequenceStart(id~, tag~) => {
      if id != 0 || tag is Some(_) || self.stack.length() >= 64 {
        self.invalid = true
        return
      }
      self.stack.push({
        value: if event is MappingStart(..) {
          Json::object(Map([]))
        } else {
          Json::array([])
        },
        key: None,
      })
    }
    MappingEnd | SequenceEnd =>
      if self.stack.pop() is Some(frame) && frame.key is None {
        self.consume(frame.value)
      } else {
        self.invalid = true
      }
    _ => ()
  }
}

///|
fn ConfigScan::consume(self : ConfigScan, node : Json) -> Unit {
  if self.stack.last() is Some(frame) {
    match frame.value {
      Array(items) => items.push(node)
      Object(fields) =>
        match frame.key {
          Some(key) => {
            fields[key] = node
            frame.key = None
          }
          None =>
            if node is String(key) && !key.is_empty() && !fields.contains(key) {
              frame.key = Some(key)
            } else {
              self.invalid = true
            }
        }
      _ => self.invalid = true
    }
  } else if self.root is None {
    self.root = Some(node)
  } else {
    self.invalid = true
  }
}

///|
/// Decode JSON or restricted YAML. Parser errors never echo credential text.
pub fn Config::parse_kubeconfig(
  input : String,
  metrics~ : @observability.Metrics = @observability.Metrics::new(),
) -> Config raise @core.OperatorError {
  if input.length() > 1048576 {
    raise @core.Capacity("kubeconfig input limit")
  }
  let value = if input.trim_start().has_prefix("{") {
    @strictjson.parse(input, max_depth=64) catch {
      _ => raise @core.Invalid("invalid JSON kubeconfig")
    }
  } else {
    let scan : ConfigScan = {
      stack: [],
      nodes: 0,
      invalid: false,
      root: None,
      documents: 0,
    }
    let parser = @yaml.Parser(input)
    parser.keep_tags(true)
    parser.load(scan, true) catch {
      _ => raise @core.Invalid("invalid YAML kubeconfig")
    }
    guard !scan.invalid &&
      scan.documents == 1 &&
      scan.stack.is_empty() &&
      scan.root is Some(root) else {
      raise @core.Invalid("unsupported or unbounded YAML kubeconfig")
    }
    root
  }
  Config::from_kubeconfig(value, metrics~)
}

///|
/// Resolve CA/tokenFile relative to the kubeconfig file, as Kubernetes expects.
pub async fn Config::load_kubeconfig(
  path : String,
  metrics~ : @observability.Metrics = @observability.Metrics::new(),
) -> Config {
  let config = Config::parse_kubeconfig(
    @utf8.decode(read_bounded_file(path, 1048576)),
    metrics~,
  )
  let absolute = @fs.realpath(path).replace_all(old="\\", new="/")
  let parent = match absolute.rev_split_once("/") {
    Some((dir, _)) => dir.to_owned()
    None => "."
  }
  fn resolve(value : String) -> String {
    if value.is_empty() ||
      value.has_prefix("/") ||
      (value.length() > 1 && value[1] == ':') {
      value
    } else {
      parent + "/" + value
    }
  }
  Config::new(
    config.server,
    token=config.token,
    token_file=resolve(config.token_file),
    ca_file=resolve(config.ca_file),
    metrics~,
  )
}
