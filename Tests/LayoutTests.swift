import AppKit

/// Where cards go and what the pointer means there.
@main struct LayoutTests {
    static let area = CGRect(x: 0, y: 0, width: 1512, height: 949)
    static let icon = CGRect(x: 700, y: 5, width: 57, height: 105)

    static func layout(_ sizes: [CGSize], anchor: CGRect = icon, edge: PeekEdge = .bottom, area: CGRect = area,
                       pictures: Bool = true) -> PeekLayout {
        PeekLayout(windows: sizes, titleWidths: sizes.map { _ in 150 }, anchor: anchor, edge: edge, area: area,
                   previewHeight: 132, showsPictures: pictures)
    }

    static func main() {
        let wide = CGSize(width: 1512, height: 870), tall = CGSize(width: 500, height: 900), strip = CGSize(width: 1500, height: 200)

        // Pictures keep the window's shape, so there is nothing to fill with bars.
        for size in [wide, tall, strip, CGSize(width: 300, height: 90)] {
            let picture = PeekLayout.pictureSize(size, height: 132)
            precondition(abs(picture.width / picture.height - size.width / size.height) < size.width / size.height * 0.03)
            precondition(picture.width <= size.width && picture.height <= 132)
        }

        // A few windows are cards above the icon, clear of it and on the screen.
        let row = layout([wide, tall, strip])
        precondition(row.style == .row && row.cells.count == 3)
        precondition(row.slab.minY > icon.maxY && area.contains(row.slab))
        precondition(abs(row.slab.midX - icon.midX) < 1)
        for (a, b) in zip(row.cells, row.cells.dropFirst()) { precondition(a.frame.maxX <= b.frame.minX) }
        for cell in row.cells {
            let bounds = CGRect(origin: .zero, size: cell.frame.size)
            for part in [cell.icon, cell.title, cell.picture, cell.power] { precondition(bounds.insetBy(dx: -1, dy: -1).contains(part)) }
        }

        // Icons at the ends keep the popup on the screen.
        for x in [0.0, 1455] {
            let slab = layout([wide, wide, wide], anchor: CGRect(x: x, y: 5, width: 57, height: 105)).slab
            precondition(area.insetBy(dx: 7, dy: 7).contains(slab))
        }

        // Too many for the width become a list, and a very long list scrolls.
        let many = layout(Array(repeating: wide, count: 9))
        precondition(many.style == .list && many.maxScroll == 0)
        let endless = layout(Array(repeating: wide, count: 60))
        precondition(endless.style == .list && endless.maxScroll > 0 && area.contains(endless.slab))
        precondition(endless.scroll(showing: 59, from: 0) == endless.maxScroll)
        precondition(endless.scroll(showing: 0, from: endless.maxScroll) == 0)
        precondition(endless.scroll(showing: 2, from: 0) == 0)
        // Without Screen Recording there are only titles.
        precondition(layout([wide], pictures: false).style == .list)

        // A Dock at the side stacks the cards beside it.
        for edge in [PeekEdge.left, .right] {
            let anchor = CGRect(x: edge == .left ? 5 : 1450, y: 400, width: 57, height: 57)
            let column = layout([wide, tall], anchor: anchor, edge: edge)
            precondition(column.style == .column && area.contains(column.slab))
            precondition(edge == .left ? column.slab.minX > anchor.maxX : column.slab.maxX < anchor.minX)
            precondition(column.cells[0].frame.width == column.cells[1].frame.width)
        }
        // A second display to the left has negative coordinates.
        let other = CGRect(x: -1920, y: 100, width: 1920, height: 1055)
        precondition(other.contains(layout([wide, wide], anchor: CGRect(x: -900, y: 105, width: 57, height: 105), area: other).slab))

        // The gap between two cards belongs to one of them.
        let y = row.slab.midY
        for x in stride(from: row.slab.minX + 8, to: row.slab.maxX - 8, by: 1) {
            precondition(row.cell(at: CGPoint(x: x, y: y), scroll: 0) != nil)
        }
        precondition(row.cell(at: CGPoint(x: row.slab.minX - 5, y: y), scroll: 0) == nil)
        let first = row.cells[0]
        let power = CGPoint(x: row.slab.minX + first.frame.minX + first.power.midX, y: row.slab.maxY - first.frame.minY - first.power.midY)
        precondition(row.isOnPower(power, cell: 0, scroll: 0))
        precondition(!row.isOnPower(CGPoint(x: row.slab.minX + first.frame.midX, y: y), cell: 0, scroll: 0))
        // Scrolling moves what is under a resting pointer.
        let top = CGPoint(x: endless.slab.midX, y: endless.slab.maxY - 20)
        precondition(endless.cell(at: top, scroll: 0) == 0 && endless.cell(at: top, scroll: 34 * 5) == 5)

        // The way to the popup, straight or to its far end.
        let slab = row.slab
        precondition(PeekLayout.isBetween(CGPoint(x: icon.midX, y: icon.maxY + 4), anchor: icon, slab: slab, edge: .bottom))
        precondition(!PeekLayout.isBetween(CGPoint(x: slab.maxX + 60, y: icon.maxY + 4), anchor: icon, slab: slab, edge: .bottom))
        let start = CGPoint(x: icon.midX, y: 40)
        func aims(_ dx: CGFloat, _ dy: CGFloat) -> Bool {
            PeekLayout.isAimed(from: start, through: CGPoint(x: start.x + dx, y: start.y + dy), at: slab, edge: .bottom)
        }
        precondition(aims(0, 20) && aims(40, 14) && aims(-40, 14))
        precondition(!aims(60, 3) && !aims(60, 0) && !aims(10, -20)) // along the Dock, or away
        print("LayoutTests passed")
    }
}
