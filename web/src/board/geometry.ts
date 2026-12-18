import type { Region } from '../api'

// A schematic map of Britain, drawn for this project. Regions are polygons
// that share corner points exactly, so two regions border each other when
// their outlines share an edge. The borders must match the rules (see
// docs/rules.md, appendix A); a test checks this.

type Point = [number, number]

export const viewBox = { width: 440, height: 700 }

export const regionShapes: Record<Region, Point[]> = {
  Moray: [[150, 20], [270, 30], [300, 110], [265, 175], [200, 165], [120, 150], [95, 90]],
  Strathclyde: [[120, 150], [200, 165], [265, 175], [285, 215], [250, 250], [205, 255], [150, 265], [130, 240], [90, 200]],
  Lancaster: [[150, 265], [205, 255], [215, 340], [175, 380], [150, 385], [140, 320]],
  Northumbria: [[205, 255], [250, 250], [285, 215], [305, 270], [325, 340], [340, 395], [270, 390], [215, 340]],
  Gwynedd: [[150, 385], [175, 380], [190, 455], [165, 490], [120, 480], [95, 440], [110, 400]],
  Warwick: [[175, 380], [215, 340], [270, 390], [245, 480], [190, 455]],
  Essex: [[270, 390], [340, 395], [378, 445], [365, 515], [330, 560], [270, 580], [245, 480]],
  Devon: [[165, 490], [190, 455], [245, 480], [270, 580], [210, 600], [140, 625], [70, 650], [65, 620], [120, 575], [160, 540]],
}

/** Where each region's name and followers go. */
export const regionAnchors: Record<Region, Point> = {
  Moray: [195, 95],
  Strathclyde: [190, 208],
  Lancaster: [178, 318],
  Northumbria: [272, 315],
  Gwynedd: [140, 430],
  Warwick: [222, 405],
  Essex: [312, 480],
  Devon: [195, 560],
}

export const pathFor = (points: Point[]) => 'M' + points.map(([x, y]) => `${x},${y}`).join('L') + 'Z'

const key = ([x, y]: Point) => `${x},${y}`

/** Pairs of regions whose outlines share an edge. */
export function sharedEdges(): [Region, Region][] {
  const edges = new Map<string, Region[]>()
  for (const [region, points] of Object.entries(regionShapes) as [Region, Point[]][]) {
    points.forEach((p, i) => {
      const q = points[(i + 1) % points.length]
      const id = [key(p), key(q)].sort().join('|')
      edges.set(id, [...(edges.get(id) ?? []), region])
    })
  }
  const pairs = new Set<string>()
  for (const regions of edges.values()) {
    if (regions.length === 2) pairs.add([...regions].sort().join('|'))
  }
  return [...pairs].map((p) => p.split('|') as [Region, Region])
}
