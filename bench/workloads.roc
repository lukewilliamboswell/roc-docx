app [target] {
	docx: "../package/main.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
}

# What writing, reading and editing a document costs, and how the cost grows
# with the document. See "Benchmark workloads" in docs/contributing.adoc.

import star.Bench
import star.Star
import docx.Build
import docx.Comments
import docx.Docx
import docx.Document
import docx.Opc
import docx.WmlWrite
import docx.XmlTree
import Samples

target = Star.suite([
	Bench.workload({
		name: "write paragraphs",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.paragraphs(n),
		run: |document| write(document),
	}),
	Bench.workload({
		name: "write runs",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.runs(n),
		run: |document| write(document),
	}),
	Bench.workload({
		name: "write table rows",
		cases: [64, 128, 256, 512, 1024],
		max_growth: Linear,
		setup: |n| Samples.table(n, 4),
		run: |document| write(document),
	}),
	Bench.workload({
		name: "write table columns",
		cases: [16, 32, 64, 128, 256],
		max_growth: Linear,
		setup: |n| Samples.table(4, n),
		run: |document| write(document),
	}),
	Bench.workload({
		name: "write escaped text",
		cases: [4096, 8192, 16384, 32768, 65536],
		max_growth: Linear,
		setup: |n| Samples.escaped(n),
		run: |document| write(document),
	}),
	Bench.workload({
		name: "render body",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.paragraph_blocks(n),
		run: |blocks| render_body(blocks),
	}),
	Bench.workload({
		name: "package one part",
		cases: [16384, 32768, 65536, 131072, 262144],
		max_growth: Linear,
		setup: |n| Samples.part_bytes(n),
		run: |bytes| packaged(bytes),
	}),
	Bench.workload({
		name: "add footnotes",
		cases: [16, 32, 64, 128, 256],
		max_growth: Linear,
		setup: |n| { document: Samples.paragraphs(4), n },
		run: |{ document, n }| Samples.with_footnotes(document, n),
	}),
	Bench.workload({
		name: "add a comment",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.paragraphs(n),
		run: |document| add_comment(document, 0),
	}),
	Bench.workload({
		name: "comment every paragraph",
		cases: [16, 32, 64, 128, 256],
		max_growth: Quadratic,
		setup: |n| Samples.paragraphs(n),
		run: |document| comment_every_paragraph(document),
	}),
	Bench.workload({
		name: "replace text tracked",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.paragraphs(n),
		run: |document| replace_tracked(document),
	}),
	Bench.workload({
		name: "accept all changes",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| Samples.revised(n),
		run: |document| accept_all(document),
	}),
	Bench.workload({
		name: "parse paragraphs",
		cases: [256, 512, 1024, 2048, 4096],
		max_growth: Linear,
		setup: |n| write(Samples.paragraphs(n)),
		run: |bytes| parse(bytes),
	}),
	Bench.scenario({
		name: "write a report",
		setup: || Samples.report(),
		run: |document| write(document),
	}),
	Bench.scenario({
		name: "read a report",
		setup: || write(Samples.report()),
		run: |bytes| Docx.text(parse(bytes)),
	}),
])

## The bytes of `document`.
write : Document -> List(U8)
write = |document| match Docx.to_bytes(document) {
	Ok(bytes) => bytes
	Err(error) => crash "writing failed: ${Str.inspect(error)}"
}

## The document `bytes` hold.
parse : List(U8) -> Document
parse = |bytes| match Docx.parse(bytes) {
	Ok(read) => read.document
	Err(error) => crash "reading failed: ${Str.inspect(error)}"
}

## The main document part's XML for `blocks`, without the package around it.
render_body : List(Document.Block) -> List(U8)
render_body = |blocks| {
	shell = Element({ name: { namespace: Uri(Samples.wordprocessingml), local: "document", prefix: Prefix("w") }, bindings: [], attributes: [], children: [] })
	written = match WmlWrite.document(shell, blocks, { relationships: [], footnotes: [], endnotes: [], comments: [] }) {
		Ok(done) => done
		Err(error) => crash "writing the body failed: ${Str.inspect(error)}"
	}
	match XmlTree.render(written.tree) {
		Ok(bytes) => bytes
		Err(error) => crash "rendering the body failed: ${Str.inspect(error)}"
	}
}

## A package holding `bytes` as its main document part.
packaged : List(U8) -> List(U8)
packaged = |bytes| {
	graph = {
		relationships: [{ id: "rId1", kind: Opc.officedocument_relationship, target: "/word/document.xml", mode: Internal }],
		parts: [{ name: "/word/document.xml", content_type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml", relationships: [] }],
	}
	match Opc.to_bytes(graph, |_| Bytes(bytes)) {
		Ok(archive) => archive
		Err(error) => crash "packaging failed: ${Str.inspect(error)}"
	}
}

## `document` with a comment on the four bytes of its text from `start`.
add_comment : Document, U64 -> Document
add_comment = |document, start| {
	span : Comments.Span
	span = { start, end: start + 4 }
	match Docx.add_comment(document, span, { author: "Ada Byrne", content: Text("Check this.") }) {
		Ok(added) => added.document
		Err(error) => crash "commenting failed: ${Str.inspect(error)}"
	}
}

## `document` with a comment on the first word of each paragraph, added one
## at a time.
comment_every_paragraph : Document -> Document
comment_every_paragraph = |document| {
	var $document = document
	for start in paragraph_starts(Docx.text(document)) {
		$document = add_comment($document, start)
	}
	$document
}

## `document` with the first word of its middle paragraph replaced as a
## tracked change.
replace_tracked : Document -> Document
replace_tracked = |document| {
	starts = paragraph_starts(Docx.text(document))
	start = starts.get(starts.len() // 2) ?? 0
	match Docx.replace_text(document, { start, end: start + 4 }, "Entry", Tracked({ author: "Ada Byrne", date: Unset })) {
		Ok(replaced) => replaced
		Err(error) => crash "replacing failed: ${Str.inspect(error)}"
	}
}

## `document` with every tracked change accepted.
accept_all : Document -> Document
accept_all = |document| match Docx.accept_all(document) {
	Ok(accepted) => accepted
	Err(error) => crash "accepting failed: ${Str.inspect(error)}"
}

## The byte offset of each paragraph's text in `text`, where paragraphs are
## separated by line feeds.
paragraph_starts : Str -> List(U64)
paragraph_starts = |text| {
	bytes = text.to_utf8()
	var $starts = [0]
	for index in (0.U64).until(bytes.len()) {
		if bytes.get(index) == Ok('\n') {
			$starts = $starts.append(index + 1)
		}
	}
	$starts.drop_if(|start| start + 4 > bytes.len())
}
