import Foundation

/// Extension point for internal teams to plug custom pre-processors.
struct IdentityMarkdownTransform: MarkdownTransform {
    func transform(_ markdown: String) -> String { markdown }
}

enum MarkdownTransformPipeline {
    private static var transforms: [MarkdownTransform] = [
        IdentityMarkdownTransform(),
        AIMarkdownCleanupTransform()
    ]
    private static var didRegisterDefaults = true

    static func register(_ transform: MarkdownTransform) {
        transforms.append(transform)
    }

    /// Ensures built-in AI cleanup is registered (idempotent for tests / late init).
    static func ensureDefaultTransforms() {
        guard !didRegisterDefaults else { return }
        transforms.append(AIMarkdownCleanupTransform())
        didRegisterDefaults = true
    }

    static func apply(_ markdown: String) -> String {
        transforms.reduce(markdown) { partial, transform in
            transform.transform(partial)
        }
    }
}
