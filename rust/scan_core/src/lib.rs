fn normalize_qr(value: &str) -> String {
    value
        .chars()
        .filter_map(|c| match c {
            '\u{feff}' | '\u{200b}'..='\u{200d}' | '\0' => None,
            '｜' | '¦' => Some('|'),
            other => Some(other),
        })
        .collect::<String>()
        .trim()
        .to_owned()
}

const NAME_LABELS: &[&str] = &["họ và tên", "ho va ten", "full name", "họ, chữ đệm và tên"];
const NON_NAMES: &[&str] = &[
    "cộng hòa", "xã hội", "việt nam", "độc lập", "căn cước", "citizen", "identity",
    "socialist", "republic", "date of birth", "nationality", "place of", "quê quán",
    "que quan", "nơi thường trú", "noi thuong tru", "nơi cư trú", "noi cu tru",
];

fn is_name(value: &str) -> bool {
    let lower = value.to_lowercase();
    (5..=50).contains(&value.encode_utf16().count())
        && !value.contains(':')
        && !value.chars().any(|c| c.is_ascii_digit())
        && value.split_whitespace().nth(1).is_some()
        && !NON_NAMES.iter().chain(NAME_LABELS).any(|label| lower.contains(label))
}

fn extract_name(value: &str) -> &str {
    let mut lines = value.lines().map(str::trim).filter(|line| !line.is_empty()).peekable();
    while let Some(line) = lines.next() {
        let lower = line.to_lowercase();
        if !NAME_LABELS.iter().any(|label| lower.contains(label)) {
            continue;
        }
        if let Some((_, candidate)) = line.split_once(':') {
            let candidate = candidate.trim();
            if is_name(candidate) {
                return candidate;
            }
        }
        if let Some(&candidate) = lines.peek() {
            if is_name(candidate) {
                return candidate;
            }
        }
    }
    ""
}

// The caller provides a writable UTF-8 buffer of `len` bytes. Both operations
// return at most that many bytes and never retain the pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietsage_scan_transform(
    operation: u32,
    buffer: *mut u8,
    len: usize,
) -> usize {
    if buffer.is_null() || len == 0 {
        return 0;
    }
    let bytes = unsafe { std::slice::from_raw_parts_mut(buffer, len) };
    let Ok(input) = std::str::from_utf8(bytes) else {
        return 0;
    };
    let output = match operation {
        0 => normalize_qr(input),
        1 => extract_name(input).to_owned(),
        _ => return 0,
    };
    bytes[..output.len()].copy_from_slice(output.as_bytes());
    output.len()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalizes_alternative_qr_separators() {
        assert_eq!(normalize_qr(" \u{feff}123｜NGUYỄN VĂN AN¦ABC\0 "), "123|NGUYỄN VĂN AN|ABC");
    }

    #[test]
    fn ocr_rejects_origin_where_name_was_missing() {
        assert_eq!(extract_name("Họ và tên:\r\nQuê quán: Xã An Bình"), "");
        assert_eq!(extract_name("Họ và tên:\nNguyễn Văn An\nQuê quán: Xã An Bình"), "Nguyễn Văn An");
    }
}
