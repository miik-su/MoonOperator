///|
#borrow(out)
extern "c" fn working_set(out : FixedArray[Int64], len : Int32) -> Bool = "moonoperator_working_set"

///|
/// OS process accounting. The peak is cumulative since process start,
/// not a per-stage peak or a GC live-heap statistic.
pub async fn memory() -> Json {
  if @async.platform is Windows {
    let counts = FixedArray::make(2, 0L)
    guard working_set(counts, counts.length()) &&
      counts[0] > 0L &&
      counts[1] >= counts[0] else {
      fail("invalid Windows working set sample")
    }
    return {
      "available": true,
      "unit": "KiB",
      "scope": "Windows process working set and peak since start; no GC live-heap measurement",
      "working_set_kib": counts[0].to_double(),
      "peak_working_set_kib": counts[1].to_double(),
    }
  }
  guard @async.platform is Linux else {
    return {
      "available": false,
      "reason": "process accounting requires Linux or Windows",
    }
  }
  let text = @fs.read_file("/proc/self/status").text()
  let values : Map[String, Json] = {
    "available": Json::boolean(true),
    "unit": Json::string("KiB"),
    "scope": Json::string(
      "this process; peak is since process start; no GC live-heap measurement",
    ),
  }
  for (name, output) in [("VmRSS:", "rss_kib"), ("VmHWM:", "peak_rss_kib")] {
    let mut found = false
    for line in text.split("\n") {
      if line.strip_prefix(name) is Some(value) {
        let tokens = value
          .trim()
          .split(" ")
          .filter(s => !s.is_empty())
          .collect()
        guard tokens is [number, "kB"] else {
          fail("unexpected proc memory unit")
        }
        let value = @json.parse(number.to_owned())
        guard value is Number(n, ..) && n > 0.0 else {
          fail("invalid proc memory sample")
        }
        values[output] = value
        found = true
      }
    }
    guard found else { fail("kernel memory metric missing") }
  }
  Json::object(values)
}
