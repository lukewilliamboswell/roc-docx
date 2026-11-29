app [target] {
	docx: "../package/main.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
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
