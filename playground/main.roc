app [main] {
	docx: "../package/main.roc",
	pf: platform "https://github.com/lukewilliamboswell/roc-signals/releases/download/0.9.0/JAu7BjP134pU5oHivjg6HEc46wFFS5arKE5fKeGAi9xJ.tar.zst",
}

import pf.Engine
import Playground

## The roc-docx playground, served at /playground/ beside the manual.
## `blueprint run playground` builds playground/dist with the matching
## roc-signals runtime and worker. The manual's fonts belong at
## ../_roc-docs/fonts/ relative to the served playground.
main : Engine.Program
main = Playground.program
