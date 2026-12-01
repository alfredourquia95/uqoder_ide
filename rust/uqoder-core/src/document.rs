/// A UTF-8 document together with the revision used for optimistic locking.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DocumentSnapshot {
    pub path: String,
    pub content: String,
    pub revision: u64,
}

impl DocumentSnapshot {
    pub fn new(path: impl Into<String>, content: impl Into<String>) -> Self {
        let content = content.into();
        let revision = content_revision(&content);
        Self {
            path: path.into(),
            content,
            revision,
        }
    }
}

/// Derives a deterministic revision using only `std` (64-bit FNV-1a).
///
/// Revisions are optimistic-concurrency tokens, not cryptographic hashes.
pub fn content_revision(content: &str) -> u64 {
    const OFFSET_BASIS: u64 = 0xcbf29ce484222325;
    const PRIME: u64 = 0x100000001b3;

    content.as_bytes().iter().fold(OFFSET_BASIS, |hash, byte| {
        (hash ^ u64::from(*byte)).wrapping_mul(PRIME)
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn revision_depends_only_on_content() {
        let first = DocumentSnapshot::new("first.txt", "hello");
        let same = DocumentSnapshot::new("other.txt", "hello");
        let changed = DocumentSnapshot::new("first.txt", "hello!");

        assert_eq!(first.revision, same.revision);
        assert_ne!(first.revision, changed.revision);
        assert_eq!(first.revision, content_revision(&first.content));
    }
}
