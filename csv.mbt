///|
/// Single OHLCV bar parsed from CSV text with its trading date label.
#derive(Eq, Debug)
pub(all) struct CsvBar {
  date : String
  candle : Candle
}

///|
fn is_ascii_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r' || c == '\n'
}

///|
fn trim_ascii(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && is_ascii_space(chars[start]) {
    start = start + 1
  }
  while end > start && is_ascii_space(chars[end - 1]) {
    end = end - 1
  }
  let out = StringBuilder()
  for i = start; i < end; i = i + 1 {
    out.write_char(chars[i])
  }
  out.to_string()
}

///|
fn split_by_char(s : String, sep : Char) -> Array[String] {
  let out : Array[String] = []
  let buf = StringBuilder()
  for c in s {
    if c == sep {
      out.push(buf.to_string())
      buf.reset()
    } else {
      buf.write_char(c)
    }
  }
  out.push(buf.to_string())
  out
}

///|
fn parse_decimal_double(raw : String) -> Double? {
  let s = trim_ascii(raw)
  let chars = s.to_array()
  let n = chars.length()
  if n == 0 {
    return None
  }
  let mut i = 0
  let mut neg = false
  if chars[i] == '-' {
    neg = true
    i = i + 1
  } else if chars[i] == '+' {
    i = i + 1
  }
  if i >= n {
    return None
  }
  let mut int_part = 0.0
  let mut frac_part = 0.0
  let mut frac_scale = 1.0
  let mut seen_dot = false
  let mut seen_digit = false
  while i < n {
    let c = chars[i]
    if c >= '0' && c <= '9' {
      let d = (c.to_int() - '0'.to_int()).to_double()
      if seen_dot {
        frac_part = frac_part * 10.0 + d
        frac_scale = frac_scale * 10.0
      } else {
        int_part = int_part * 10.0 + d
      }
      seen_digit = true
      i = i + 1
    } else if c == '.' && !seen_dot {
      seen_dot = true
      i = i + 1
    } else {
      return None
    }
  }
  if !seen_digit {
    return None
  }
  let val = int_part + frac_part / frac_scale
  Some(if neg { -val } else { val })
}

///|
/// Parse OHLCV CSV text (`date,open,high,low,close,volume`) into `CsvBar` items.
/// Handles both `\n` and `\r\n` line endings, skips blank lines, headers, and malformed rows.
pub fn parse_ohlcv_csv(csv_text : String) -> Array[CsvBar] {
  let out : Array[CsvBar] = []
  let lines = split_by_char(csv_text, '\n')
  for i = 0; i < lines.length(); i = i + 1 {
    let line = trim_ascii(lines[i])
    if line.length() == 0 {
      continue
    }
    let cols = split_by_char(line, ',')
    if cols.length() < 6 {
      continue
    }
    let date = trim_ascii(cols[0])
    if date.length() == 0 {
      continue
    }
    match
      (
        parse_decimal_double(cols[1]),
        parse_decimal_double(cols[2]),
        parse_decimal_double(cols[3]),
        parse_decimal_double(cols[4]),
        parse_decimal_double(cols[5]),
      ) {
      (Some(open), Some(high), Some(low), Some(close), Some(volume)) =>
        if high >= low && open >= 0.0 && close >= 0.0 && volume >= 0.0 {
          out.push({ date, candle: Candle::new(open, high, low, close, volume) })
        }
      _ => ()
    }
  }
  out
}

///|
/// Extract raw `Candle` array from parsed `CsvBar` rows.
pub fn csv_bars_to_candles(bars : Array[CsvBar]) -> Array[Candle] {
  bars.map(fn(b) { b.candle })
}
