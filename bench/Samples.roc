import docx.Build
import docx.Docx
import docx.Document

## The documents the workloads measure, each built from the package's
## constructors at a size.
Samples := [].{

	## The WordprocessingML namespace.
	wordprocessingml : Str
	wordprocessingml = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"

	## A document of `n` paragraphs.
	paragraphs : U64 -> Document
	paragraphs = |n| Build.append(blank(), Samples.paragraph_blocks(n))

	## `n` paragraphs, each of about 90 bytes in three runs, the middle one
	## bold.
	paragraph_blocks : U64 -> List(Document.Block)
	paragraph_blocks = |n|
		each(
			n,
			|index|
				Build.paragraph(
					{},
					[
						Build.text("Item ${index.to_str()} of the schedule ", {}),
						Build.text("arrives on Monday", { bold: On }),
						Build.text(" and is checked by the receiving clerk.", {}),
					],
				),
		)

	## A document of `n` paragraphs, each with a tracked insertion and a
	## tracked deletion.
	revised : U64 -> Document
	revised = |n| {
		change = |kind, words| Revision({ kind, author: "Ada Byrne", date: Unset, content: [Build.text(words, {})], preserved: [] })
		content = each(
			n,
			|index|
				Build.paragraph(
					{},
					[
						Build.text("Item ${index.to_str()} arrives ", {}),
						change(Insertion, "on Monday "),
						change(Deletion, "on Friday "),
						Build.text("and is checked.", {}),
					],
				),
		)
		Build.append(blank(), content)
	}

	## A document of one paragraph of `n` runs, alternately plain and italic.
	runs : U64 -> Document
	runs = |n| {
		content = each(n, |index| Build.text("word ${index.to_str()} ", { italic: if (index % 2 == 0) Unset else On }))
		Build.append(blank(), [Build.paragraph({}, content)])
	}

	## A document of one table of `rows` rows and `columns` columns, the first
	## row a header row.
	table : U64, U64 -> Document
	table = |rows, columns| {
		cell = |row, column| Build.cell({}, [Build.paragraph({}, [Build.text("R${row.to_str()}C${column.to_str()}", {})])])
		grid = each(rows, |row| each(columns, |column| cell(row, column)))
		Build.append(blank(), [Build.table({ header_rows: 1 }, grid)])
	}

	## A document of one run of `n` bytes, a fifth of them characters XML
	## escapes.
	escaped : U64 -> Document
	escaped = |n| {
		chunk = "a<b&c>d\"e"
		text = Str.repeat(chunk, n // chunk.to_utf8().len())
		Build.append(blank(), [Build.paragraph({}, [Build.text(text, {})])])
	}

	## `n` bytes of text that compress as markup does: a repeated element
	## whose contents vary.
	part_bytes : U64 -> List(U8)
	part_bytes = |n| {
		var $bytes = List.with_capacity(n + 64)
		var $index = 0.U64
		while $bytes.len() < n {
			$bytes = $bytes.concat("<w:p><w:r><w:t>Line ${$index.to_str()} of the part</w:t></w:r></w:p>".to_utf8())
			$index = $index + 1
		}
		$bytes.take_first(n)
	}

	## `document` with `n` footnotes added one at a time, each referenced
	## from a paragraph of its own.
	with_footnotes : Document, U64 -> Document
	with_footnotes = |document, n| {
		var $document = document
		for index in (0.U64).until(n) {
			noted = match Build.footnote($document, [Build.text("Source ${index.to_str()}.", {})]) {
				Ok(done) => done
				Err(error) => crash "adding a footnote failed: ${Str.inspect(error)}"
			}
			$document = Build.append(noted.document, [Build.paragraph({}, [Build.text("Claim ${index.to_str()}", {}), noted.reference])])
		}
		$document
	}

	## A quarterly report: properties, a header and footer, a footnote,
	## headings, paragraphs, a bulleted list and a 24-row table.
	report : () -> Document
	report = || {
		created = Docx.new_document({ title: Text("Quarterly sales"), creator: Text("Iris Cole"), created: Date("2026-10-05T09:00:00Z") }) ?? crash "the report's properties are invalid"
		headed = Build.header(created, {}, [Build.paragraph({ alignment: Right }, [Build.text("Harbour Lane Bakery: quarterly sales", { italic: On })])]) ?? crash "the report's header failed"
		footed = Build.footer(headed, {}, [Build.paragraph({ alignment: Center }, [Build.text("Page ", {}), Build.page_number, Build.text(" of ", {}), Build.page_count])]) ?? crash "the report's footer failed"
		noted = Build.footnote(footed, [Build.text("Wholesale orders are left out.", {})]) ?? crash "the report's footnote failed"
		cell = |text| Build.cell({}, [Build.paragraph({}, [Build.text(text, {})])])
		rows = each(24, |week| [cell("Week ${(week + 1).to_str()}"), cell("${(1200 + 37 * week).to_str()}"), cell("${(800 + 23 * week).to_str()}"), cell("${(2000 + 60 * week).to_str()}")])
		prose = each(40, |index| Build.paragraph({}, [Build.text("Paragraph ${index.to_str()} describes the week's sales at both shops, ", {}), Build.text("the busiest days", { bold: On }), Build.text(" and what changed.", {})]))
		Build.append(
			noted.document,
			List.concat(
				[
					Build.paragraph({ style: Heading(1) }, [Build.text("Quarterly sales", {})]),
					Build.paragraph({}, [Build.text("Sales at both shops peaked in August", {}), noted.reference, Build.text(".", {})]),
					Build.list_item({}, [Build.text("August was the best month of the quarter.", {})]),
					Build.list_item({}, [Build.text("Sunday baking starts in December.", {})]),
					Build.table({ widths: [3026, 2000, 2000, 2000], header_rows: 1 }, List.prepend(rows, [cell("Week"), cell("Quay Street"), cell("Mill Row"), cell("Total")])),
				],
				prose,
			),
		)
	}
}

blank : () -> Document
blank = || Docx.new_document({}) ?? crash "an empty document has no properties to refuse"

# The values `f` gives for 0 up to `n`.
each : U64, (U64 -> a) -> List(a)
each = |n, f| {
	var $values = List.with_capacity(n)
	for index in (0.U64).until(n) {
		$values = $values.append(f(index))
	}
	$values
}
