app [target] {
	docx: "../package/main.roc",
	star: platform "../../roc-fuzz/platform/main.roc",
}

import star.Fuzz
import star.Star
import RevisionAlgebraTarget
import CommentAnchorsTarget

# roc test runs these specifications with the suite.
import RevisionAlgebraSpec
import CommentAnchorsSpec

target = Star.suite([
	RevisionAlgebraTarget.target,
	CommentAnchorsTarget.target,
])
