///|
pub impl Debug for OperatorError with fn to_repr(self) {
  @debug.Repr(
    match self {
      Invalid(_) => "Invalid"
      Api(code, _) => "Api(\{code})"
      Capacity(_) => "Capacity"
      CacheCapacity(_) => "CacheCapacity"
      QueueCapacity(_) => "QueueCapacity"
      ListCapacity(_) => "ListCapacity"
      Transport(_) => "Transport"
    },
  )
}

///|
pub impl Eq for Scope with fn equal(self, other) {
  match self {
    Namespaced => other is Namespaced
    Cluster => other is Cluster
  }
}

///|
pub impl Debug for Scope with fn to_repr(self) {
  @debug.Repr(
    match self {
      Namespaced => "Namespaced"
      Cluster => "Cluster"
    },
  )
}

///|
pub impl Eq for GVK with fn equal(self, other) {
  self.group == other.group &&
  self.version == other.version &&
  self.kind == other.kind
}

///|
pub impl Hash for GVK with fn hash_combine(self, hasher) {
  hasher.combine_string(self.group)
  hasher.combine_string(self.version)
  hasher.combine_string(self.kind)
}

///|
pub impl Debug for GVK with fn to_repr(self) {
  @debug.Repr((self.group, self.version, self.kind))
}

///|
pub impl Eq for ResourceType with fn equal(self, other) {
  self.gvk == other.gvk &&
  self.plural == other.plural &&
  self.scope == other.scope
}

///|
pub impl Debug for ResourceType with fn to_repr(self) {
  @debug.Repr((self.gvk, self.plural, self.scope))
}

///|
pub impl Eq for Key with fn equal(self, other) {
  self.gvk == other.gvk && self.ns == other.ns && self.name == other.name
}

///|
pub impl Hash for Key with fn hash_combine(self, hasher) {
  Hash::hash_combine(self.gvk, hasher)
  hasher.combine_string(self.ns)
  hasher.combine_string(self.name)
}

///|
pub impl Debug for Key with fn to_repr(self) {
  @debug.Repr((self.gvk, self.ns, self.name))
}
