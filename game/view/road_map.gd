class_name RoadMap
extends Control
## The campaign map between battles: clay land on black glaze, painted the way the portraits are. It shows
## what has been won, where the enemy is now and the roads that lead there. Pick a road, and the army walks
## (or sails) along it. The picture is an SVG made for the window it is shown in; names, roads and the army
## are drawn over it.

signal arrived

const K := "#1b1411"          ## black glaze
const K2 := "#2b1d16"         ## thin glaze
const T := "#d0763c"          ## the clay
const T2 := "#b9612c"
const T3 := "#dc8a50"
const W := "#efe2c6"          ## added white

## what each chapter's map shows: [west, south, east, north]
const FRAME := {"eryx": [12.12, 37.18, 13.86, 38.24], "halycus": [12.12, 37.18, 13.86, 38.24], "lily": [12.12, 37.18, 13.86, 38.24],
	"landing": [10.06, 36.42, 12.86, 38.02], "tunis": [9.94, 36.34, 11.30, 37.20], "byrsa": [10.06, 36.68, 10.46, 36.96],
	"forks": [9.60, 36.42, 18.70, 42.22], "luceria": [13.95, 40.50, 16.35, 41.98], "vesuvius": [13.70, 40.42, 15.90, 41.78], "rome": [12.10, 40.62, 14.86, 42.32]}
## a map that reaches this far north has the mainland on it, with its own towns, hills and rivers. The older ones never see it
const NORTH := 39.0

## how big trees, towns and hills are drawn on a close map
const CLOSE := {"tunis": 1.2, "byrsa": 1.75, "forks": 0.85, "luceria": 1.0, "vesuvius": 1.05, "rome": 0.95}

const SICILY := [[15.65, 38.27], [15.24, 38.25], [15.05, 38.15], [14.75, 38.16], [14.40, 38.03], [14.02, 38.04], [13.86, 38.00],
	[13.70, 37.99], [13.60, 38.06], [13.54, 38.11], [13.44, 38.09], [13.37, 38.12], [13.37, 38.19], [13.31, 38.22], [13.20, 38.18],
	[13.11, 38.19], [13.06, 38.14], [12.96, 38.05], [12.88, 38.03], [12.82, 38.09], [12.77, 38.18], [12.73, 38.19], [12.66, 38.11],
	[12.57, 38.07], [12.50, 38.02], [12.48, 37.95], [12.46, 37.88], [12.43, 37.80], [12.47, 37.72], [12.52, 37.66], [12.59, 37.65],
	[12.66, 37.57], [12.74, 37.57], [12.83, 37.58], [12.91, 37.57], [13.00, 37.51], [13.08, 37.50], [13.20, 37.46], [13.27, 37.39],
	[13.42, 37.33], [13.52, 37.28], [13.60, 37.26], [13.67, 37.18], [13.94, 37.10], [14.25, 37.06], [14.50, 36.80], [14.80, 36.71],
	[15.0, 36.7], [15.09, 36.65], [15.13, 36.67], [15.09, 36.8], [15.16, 36.92], [15.27, 36.97], [15.27, 37], [15.33, 37.01], [15.28, 37.05],
	[15.3, 37.1], [15.25, 37.12], [15.25, 37.16], [15.22, 37.16], [15.18, 37.21], [15.2, 37.25], [15.22, 37.22], [15.24, 37.25], [15.26, 37.23],
	[15.25, 37.26], [15.1, 37.34], [15.1, 37.49], [15.17, 37.57], [15.22, 37.71], [15.21, 37.76], [15.5, 38.08], [15.57, 38.23]]
const AFRICA := [[4.0, 36.9], [4.79, 36.9], [5.1, 36.78], [5.09, 36.72], [5.3, 36.64], [5.46, 36.66], [5.73, 36.83], [6.2, 36.9], [6.27, 37.02], [6.42, 37.09],
	[6.54, 37.06], [6.6, 36.97], [6.82, 36.95], [6.91, 36.89], [7.16, 36.91], [7.26, 36.99], [7.18, 37.08], [7.22, 37.09], [7.38, 37.08], [7.71, 36.96],
	[7.8, 36.99], [7.77, 36.89], [7.87, 36.85],
	[8.75, 36.96], [9.22, 37.24], [9.50, 37.33], [9.74, 37.35], [9.87, 37.30], [9.93, 37.25], [10.06, 37.27],
	[10.18, 37.21], [10.25, 37.18], [10.18, 37.14], [10.08, 37.10], [10.07, 37.05], [10.12, 36.99], [10.19, 36.95], [10.25, 36.925], [10.32, 36.92],
	[10.345, 36.89], [10.352, 36.865], [10.335, 36.845], [10.315, 36.83], [10.30, 36.80], [10.285, 36.775], [10.31, 36.75], [10.35, 36.73],
	[10.42, 36.72], [10.49, 36.73], [10.55, 36.79], [10.58, 36.85], [10.66, 36.91], [10.78, 36.98], [10.90, 37.03], [10.98, 37.08],
	[11.04, 37.08], [11.09, 37.03], [11.10, 36.93], [11.11, 36.85], [11.02, 36.78], [10.93, 36.66], [10.85, 36.56], [10.74, 36.45],
	[10.62, 36.40], [10.50, 36.31], [10.46, 36.14], [10.51, 36.03], [10.65, 35.83], [10.84, 35.78], [11.07, 35.50], [11.0, 34.5], [4.0, 34.5]]
const ISLES := [[[12.28, 37.94], [12.33, 37.95], [12.37, 37.93], [12.33, 37.91]], [[12.32, 38.01], [12.35, 38.02], [12.35, 37.99]],
	[[12.03, 37.99], [12.06, 38.00], [12.08, 37.96], [12.06, 37.95]], [[11.93, 36.84], [11.99, 36.83], [12.05, 36.78], [12.03, 36.74], [11.96, 36.77]],
	[[10.79, 37.14], [10.82, 37.14], [10.82, 37.12]]]
# The mainland, from Liguria round the toe and the heel and up the Adriatic. These coasts are cut down from Natural Earth's (public domain).
# The strait at Messana is opened a little so that it shows
const ITALY := [[8.92, 44.41], [9.21, 44.31], [9.23, 44.35], [9.83, 44.04], [9.84, 44.11], [10.18, 43.96], [10.32, 43.49], [10.53, 43.25], [10.5, 42.94],
	[10.75, 42.93], [10.73, 42.8], [10.98, 42.72], [11.16, 42.56], [11.17, 42.44], [11.11, 42.45], [11.09, 42.43], [11.09, 42.4], [11.15, 42.37],
	[11.18, 42.37], [11.23, 42.42], [11.38, 42.41], [11.66, 42.28], [11.83, 42.03], [11.92, 42.04], [12.02, 41.99], [12.17, 41.88], [12.24, 41.74],
	[12.33, 41.71], [12.45, 41.63], [12.63, 41.45], [12.65, 41.47], [12.75, 41.42], [12.89, 41.4], [12.99, 41.31], [13.04, 41.23], [13.29, 41.3],
	[13.55, 41.21], [13.57, 41.21], [13.56, 41.24], [13.6, 41.25], [13.72, 41.25], [13.85, 41.15], [13.92, 41.02], [14.02, 40.92], [14.05, 40.79],
	[14.08, 40.78], [14.08, 40.83], [14.2, 40.8], [14.22, 40.83], [14.29, 40.84], [14.47, 40.73], [14.48, 40.7], [14.34, 40.62], [14.34, 40.57],
	[14.49, 40.63], [14.55, 40.61], [14.63, 40.65], [14.78, 40.67], [14.86, 40.61], [15.0, 40.4], [15.0, 40.36], [14.93, 40.33], [14.91, 40.24],
	[15.0, 40.21], [15.05, 40.17], [15.13, 40.17], [15.26, 40.07], [15.28, 40.05], [15.26, 40.03], [15.3, 40.04], [15.34, 40], [15.41, 39.99],
	[15.54, 40.08], [15.63, 40.08], [15.77, 39.89], [15.81, 39.7], [15.87, 39.56], [16.0, 39.44], [16.03, 39.34], [16.08, 39.08], [16.16, 38.95],
	[16.21, 38.93], [16.22, 38.9], [16.22, 38.81], [16.18, 38.75], [16.14, 38.72], [16.0, 38.72], [15.85, 38.66], [15.83, 38.63], [15.9, 38.58],
	[15.92, 38.52], [15.84, 38.31], [15.73, 38.24], [15.72, 38.13], [15.69, 38.08], [15.71, 38.02], [15.64, 38.01], [15.67, 37.97], [15.73, 37.93],
	[16.0, 37.92], [16.06, 37.93], [16.11, 37.97], [16.17, 38.14], [16.31, 38.28], [16.47, 38.35], [16.56, 38.42], [16.58, 38.53], [16.53, 38.7],
	[16.57, 38.79], [16.84, 38.92], [16.96, 38.94], [17.02, 38.91], [17.09, 38.92], [17.11, 38.9], [17.17, 38.96], [17.17, 39.01], [17.21, 39.03],
	[17.15, 39.05], [17.12, 39.09], [17.15, 39.21], [17.11, 39.27], [17.16, 39.41], [17.09, 39.42], [17.01, 39.49], [16.85, 39.55], [16.78, 39.61],
	[16.62, 39.62], [16.55, 39.66], [16.49, 39.77], [16.51, 39.84], [16.63, 39.97], [16.6, 40.03], [16.61, 40.08], [16.73, 40.2], [16.78, 40.3],
	[16.91, 40.45], [17.05, 40.52], [17.16, 40.51], [17.2, 40.48], [17.24, 40.46],
	[17.2, 40.42], [17.21, 40.41], [17.49, 40.31], [17.86, 40.28], [17.91, 40.25], [17.93, 40.18], [18.01, 40.1], [17.97, 40.06], [18.02, 40.04],
	[17.99, 39.99], [18.07, 39.91], [18.34, 39.8], [18.39, 39.82], [18.41, 39.98], [18.52, 40.1], [18.52, 40.14], [18.44, 40.27], [18.24, 40.46],
	[18.04, 40.56], [18.04, 40.6], [18.01, 40.65], [17.96, 40.65], [17.96, 40.67], [17.92, 40.68], [17.84, 40.69], [17.75, 40.75], [17.48, 40.83],
	[17.27, 40.98], [17.06, 41.08], [16.59, 41.21], [15.93, 41.48], [15.9, 41.54], [15.9, 41.61], [16.19, 41.79], [16.18, 41.89], [16.14, 41.92],
	[16.03, 41.94], [15.45, 41.91], [15.12, 41.93], [14.99, 42.01], [14.87, 42.03], [14.74, 42.08], [14.71, 42.18], [14.56, 42.23], [14.39, 42.37],
	[14.22, 42.47], [13.98, 42.73], [13.62, 43.56], [12.66, 44.01], [12.37, 44.25], [12.27, 44.83], [12.4, 44.79], [12.53, 44.97], [12.37, 45.07],
	[12.37, 45.01], [12.31, 45.23], [12.23, 45.2], [12.15, 45.29], [12.4, 45.54], [12.58, 45.55], [12.41, 45.44], [13.08, 45.64], [13.12, 45.77],
	[13.37, 45.74], [13.4, 45.67], [13.57, 45.79], [13.81, 45.61], [13.8, 46.4], [8.4, 46.4]]
## across the Adriatic, for a window shaped so that it shows
const EPIRUS := [[13.76, 45.61], [13.5, 45.5], [13.6, 45.14], [13.73, 45.13], [13.62, 45.07], [13.9, 44.77], [14.04, 45.04], [14.07, 44.95], [14.16, 45],
	[14.31, 45.34], [14.54, 45.31], [14.85, 45.09], [15.01, 44.57], [15.53, 44.27], [15.26, 44.33], [15.29, 44.25], [15.14, 44.28], [15.14, 44.2],
	[15.71, 43.76], [15.95, 43.69], [15.96, 43.5], [16.43, 43.55], [16.88, 43.41], [17.74, 42.84], [17.24, 43.02], [17.03, 43], [17.89, 42.79],
	[18.51, 42.41], [18.69, 42.48], [18.7, 42.39], [18.57, 42.39], [18.89, 42.28], [19.17, 41.94], [19.59, 41.82], [19.61, 41.61], [19.44, 41.59],
	[19.51, 41.49], [19.39, 41.41], [19.51, 41.28], [19.44, 41.02], [19.52, 40.92], [19.38, 40.91], [19.31, 40.65], [19.46, 40.55], [19.47, 40.35],
	[19.29, 40.42], [19.48, 40.21], [19.86, 40.05], [20.01, 39.87], [19.99, 39.69], [20.18, 39.62], [20.24, 39.4], [20.48, 39.28], [20.70, 38.98], [20.74, 39.03], [20.82, 39.11], [20.85, 39.04], [21.16, 39], [21.17, 38.87], [20.78, 38.92], [20.73, 38.81], [20.87, 38.8],
	[21.09, 38.53], [21.08, 38.34], [21.29, 38.36], [21.32, 38.5], [21.52, 38.3], [21.96, 38.41], [22.38, 38.34], [22.4, 38.45], [22.56, 38.29],
	[22.65, 38.39], [22.8, 38.23], [23.22, 38.16], [22.88, 38.05], [22.97, 37.97], [22.87, 37.94], [21.85, 38.34], [21.62, 38.15], [21.38, 38.22],
	[21.32, 38.02], [21.11, 37.88], [21.67, 37.4], [21.57, 37.16], [21.71, 36.82], [21.88, 36.73], [21.94, 36.99], [22.15, 37.02], [22.49, 36.39],
	[22.48, 36.61], [22.69, 36.81], [23.1, 36.44], [24.5, 36.5], [24.5, 46.2], [14.2, 46.4]]
## Sardinia, Corsica, Elba, Pithecusae, Malta, Corcyra, Cephallenia, the islands of Aeolus, Capreae
const FAR_ISLES := [[[9.79, 40.56], [9.8, 40.46], [9.62, 40.26], [9.73, 40.08], [9.64, 39.3], [9.52, 39.1], [9.29, 39.22], [9.17, 39.19], [9.01, 39.26], [9.08, 39.22],
	[9.03, 38.99], [8.85, 38.88], [8.72, 38.93], [8.64, 38.86], [8.56, 39.06], [8.37, 39.22], [8.45, 39.76], [8.57, 39.7], [8.51, 39.72], [8.54, 39.88],
	[8.42, 39.89], [8.38, 40.03], [8.49, 40.09], [8.48, 40.29], [8.29, 40.6], [8.15, 40.58], [8.2, 40.98], [8.28, 40.87], [8.52, 40.83], [8.82, 40.95],
	[9.23, 41.26], [9.28, 41.2], [9.42, 41.18], [9.44, 41.09], [9.47, 41.15], [9.56, 41.13], [9.51, 41.02], [9.66, 41], [9.51, 40.93], [9.73, 40.85],
	[9.66, 40.8]],
	[[8.57, 42.21], [8.69, 42.27], [8.55, 42.38], [8.66, 42.43], [8.71, 42.58], [8.79, 42.56], [9.12, 42.73], [9.29, 42.67], [9.34, 42.99], [9.42, 43.02],
	[9.56, 42.15], [9.4, 41.95], [9.35, 41.62], [9.28, 41.61], [9.35, 41.58], [9.21, 41.37], [9.1, 41.4], [9.08, 41.48], [8.8, 41.56], [8.8, 41.64],
	[8.92, 41.69], [8.66, 41.75], [8.8, 41.91], [8.61, 41.9], [8.59, 41.97], [8.75, 42.06], [8.56, 42.15]],
	[[10.44, 42.84], [10.39, 42.76], [10.42, 42.71], [10.34, 42.77], [10.15, 42.74], [10.1, 42.78], [10.16, 42.82], [10.36, 42.81], [10.41, 42.87]],
	[[13.94, 40.7], [13.86, 40.71], [13.87, 40.75], [13.86, 40.76], [13.88, 40.76], [13.97, 40.74]],
	[[14.55, 35.89], [14.53, 35.8], [14.42, 35.82], [14.34, 35.88], [14.33, 35.96], [14.38, 35.99], [14.35, 35.97]],
	[[20.09, 39.43], [20.1, 39.36], [19.88, 39.45], [19.64, 39.76], [19.85, 39.82], [19.95, 39.79], [19.85, 39.65], [19.93, 39.62], [19.94, 39.47]],
	[[20.73, 38.06], [20.51, 38.11], [20.44, 38.28], [20.42, 38.18], [20.35, 38.18], [20.44, 38.36], [20.53, 38.34], [20.57, 38.47], [20.6, 38.3],
	[20.81, 38.12]],
	[[14.93, 38.42], [15.0, 38.43], [15.0, 38.37], [14.95, 38.37]], [[14.90, 38.50], [14.97, 38.52], [14.98, 38.45], [14.92, 38.45]], [[14.80, 38.58], [14.87, 38.59], [14.88, 38.54], [14.82, 38.53]],
	[[15.20, 38.81], [15.24, 38.81], [15.23, 38.77], [15.20, 38.78]], [[14.20, 40.57], [14.27, 40.56], [14.22, 40.53]]]
## Tiber, Liris, Volturnus, Silarus, Aufidus, Bradanus, Crathis, Arnus, and the Bagradas in Africa
const FAR_RIVERS := [[[12.23, 41.74], [12.47, 41.89], [12.62, 42.12], [12.48, 42.42], [12.36, 42.75], [12.36, 43.10], [12.08, 43.50]],
	[[13.76, 41.21], [13.83, 41.42], [13.56, 41.56], [13.48, 41.80]], [[13.93, 41.02], [14.12, 41.10], [14.33, 41.18], [14.33, 41.34], [14.06, 41.50], [14.07, 41.64]],
	[[14.94, 40.48], [15.12, 40.56], [15.23, 40.78]], [[16.20, 41.36], [15.94, 41.17], [15.62, 40.98], [15.22, 40.90]],
	[[16.86, 40.38], [16.52, 40.60], [16.22, 40.76], [15.96, 40.86]], [[16.53, 39.72], [16.32, 39.55], [16.27, 39.28]], [[10.27, 43.68], [10.90, 43.72], [11.25, 43.77], [11.70, 43.70]],
	[[9.0, 36.5], [9.4, 36.62], [9.72, 36.78], [9.92, 36.86], [10.02, 36.96], [10.10, 37.02]]]
## Vesuvius and Etna first, then down the Apennines to the toe, and a few for Sicily, Africa and Sardinia
const FAR_PEAKS := [[14.43, 40.80, 0.8], [15.0, 37.75, 1.5],
	[12.75, 43.35, 1.0], [13.15, 42.85, 1.2], [13.55, 42.42, 1.4], [13.98, 42.05, 1.2], [13.30, 41.98, 0.8], [14.40, 41.62, 1.0], [15.12, 40.86, 0.9], [15.45, 40.52, 0.9], [15.85, 40.30, 1.0],
	[16.12, 39.90, 1.2], [16.62, 39.32, 1.1], [16.30, 38.52, 0.8], [15.95, 41.76, 0.9], [11.55, 42.90, 0.8],
	[13.35, 37.82, 0.9], [14.05, 37.88, 1.1], [14.55, 37.92, 0.8], [10.05, 36.42, 1.0], [10.55, 36.66, 0.7], [9.60, 37.05, 0.6], [9.35, 40.05, 1.1], [9.10, 42.20, 1.0]]
## as TOWNS, and last how many pixels to a degree the map has to have before there's room for it
const FAR_TOWNS := [["Carthage", 10.325, 36.855, 3, "car", 7, "low", 0], ["Lilybaeum", 12.445, 37.80, 2, "car", 4, "w", 0], ["Panormus", 13.36, 38.105, 2, "car", 4, "n", 0],
	["Syracuse", 15.28, 37.06, 3, "grk", 4, "w", 0], ["Messana", 15.55, 38.18, 2, "grk", 4, "w", 0], ["Rhegium", 15.68, 38.09, 2, "grk", 99, "e", 0],
	["Croton", 17.10, 39.07, 1, "grk", 99, "s", 0], ["Pandosia", 16.22, 39.32, 1, "luc", 99, "w", 0], ["Thurii", 16.50, 39.70, 1, "grk", 99, "e", 200], ["Metapontum", 16.80, 40.40, 1, "grk", 99, "w", 200],
	["Tarentum", 17.23, 40.48, 3, "grk", 99, "e", 0], ["Brundisium", 17.93, 40.63, 1, "mes", 99, "n", 200], ["Paestum", 15.02, 40.42, 1, "luc", 99, "e", 200],
	["Rome", 12.49, 41.89, 3, "rom", 99, "w", 0], ["Capua", 14.21, 41.09, 2, "rom", 99, "w", 0], ["Neapolis", 14.25, 40.85, 2, "rom", 99, "w", 0],
	["Maleventum", 14.78, 41.13, 1, "sam", 99, "e", 0], ["Luceria", 15.33, 41.51, 1, "rom", 99, "e", 0], ["Venusia", 15.82, 40.96, 1, "sam", 99, "s", 200], ["Arpi", 15.55, 41.56, 1, "dau", 99, "e", 500]]
## where a map is too small for two towns side by side, how far one is drawn from where it stands: [lon, lat]
const ASIDE := {"forks": {"Maleventum": [0.24, 0.07], "Messana": [-0.17, 0.0], "Rhegium": [0.17, -0.02], "Capua": [-0.07, 0.09], "Neapolis": [-0.10, 0.02]}}
const FAR_SEAS := [["Tyrrhenian Sea", 12.0, 39.8], ["Ionian Sea", 17.8, 37.7], ["Adriatic Sea", 17.45, 41.52]]

const LAKES := [[[10.19, 36.80], [10.20, 36.83], [10.24, 36.84], [10.272, 36.828], [10.268, 36.797], [10.23, 36.785]],
	[[10.17, 36.89], [10.19, 36.93], [10.24, 36.915], [10.28, 36.90], [10.26, 36.88], [10.21, 36.875]]]
const RIVERS := [[[13.66, 37.72], [13.56, 37.62], [13.46, 37.52], [13.38, 37.45], [13.27, 37.39]],
	[[13.20, 37.88], [13.06, 37.76], [12.98, 37.68], [12.91, 37.57]], [[12.92, 37.90], [12.72, 37.80], [12.62, 37.72], [12.59, 37.65]],
	[[9.0, 36.5], [9.4, 36.62], [9.72, 36.78], [9.92, 36.86], [10.02, 36.96], [10.10, 37.02]], [[10.02, 36.40], [10.12, 36.56], [10.22, 36.68], [10.285, 36.775]]]
## high ground: [lon, lat, size]
const PEAKS := [[12.62, 38.06, 1.1], [12.80, 38.08, 0.8], [13.02, 38.02, 0.7], [13.22, 38.08, 0.9], [13.38, 37.92, 1.1], [13.30, 37.86, 1.3], [13.46, 37.84, 1.0],
	[13.16, 37.70, 0.8], [13.34, 37.64, 1.0], [13.62, 37.62, 1.3], [13.72, 37.70, 0.9], [13.08, 37.62, 0.7], [13.66, 37.84, 0.9], [13.76, 37.46, 0.8], [12.92, 38.00, 0.7],
	[10.33, 36.66, 1.2], [10.42, 36.60, 1.0], [10.10, 36.44, 1.4], [10.22, 36.50, 1.1], [10.70, 36.80, 0.9], [10.80, 36.86, 1.0], [10.92, 36.96, 0.7], [10.62, 36.60, 0.7],
	[9.94, 36.62, 0.8], [10.02, 36.72, 0.7], [9.70, 37.10, 0.9], [9.80, 36.95, 0.8]]
## towns: [name, lon, lat, size, whose, the chapter by which it is ours, where its name goes]
const TOWNS := [["Lilybaeum", 12.445, 37.80, 3, "car", 4, "w"], ["Eryx", 12.595, 38.035, 2, "ely", 2, "e"], ["Segesta", 12.84, 37.94, 1, "ely", 2, "s"],
	["Halicyae", 12.86, 37.80, 1, "ely", 3, "s"], ["Entella", 13.12, 37.77, 1, "ely", 3, "e"], ["Mazara", 12.595, 37.665, 1, "car", 3, "e"],
	["Selinus", 12.83, 37.595, 2, "car", 4, "s"], ["Heraclea", 13.285, 37.405, 2, "car", 3, "s"], ["Akragas", 13.58, 37.30, 3, "grk", 99, "s"],
	["Panormus", 13.36, 38.105, 3, "car", 4, "s"], ["Solus", 13.53, 38.075, 1, "car", 4, "s"], ["Iaitas", 13.17, 37.95, 1, "ely", 4, "s"],
	["Cossyra", 11.96, 36.82, 1, "car", 5, "e"],
	["Carthage", 10.325, 36.855, 3, "car", 99, "n"], ["Tunis", 10.165, 36.80, 2, "car", 6, "s"], ["Utica", 10.055, 37.05, 2, "car", 99, "w"],
	["Neapolis", 10.72, 36.465, 2, "car", 6, "s"], ["Hadrumetum", 10.63, 35.82, 2, "car", 99, "w"]]
const SEAS := [["Tyrrhenian Sea", 13.0, 38.215], ["Libyan Sea", 12.8, 37.3], ["Gulf of Carthage", 10.62, 37.02], ["Libyan Sea", 11.7, 37.75]]

## the marshal with the wreath picks the road, and this is why he picks the one he does
const WHY := {"perdiccas": "It's the short one. It always is.", "craterus": "He takes the long one, for the old men's knees.",
	"seleucus": "He has had both of them paced, and this is the shorter.", "ptolemy": "The long one goes past more people, and he writes them all down."}

var camp: Campaign
var his := ""                ## the marshal whose road it is, or "" when it's yours to pick
var id := ""
var ch := 0
var roads: Array = []
var sel := -1
var hover := -1
var walking := false
var skip := false
var _free := Rect2()
var _scale := 100.0
var _org := Vector2.ZERO
var _frame: Array
var _far := false            # this map has the mainland on it
var _towns: Array = []
var _peaks: Array = []
var _paths: Array = []       # each road's points on screen
var _bg: TextureRect
var _over: Control
var _panel: PanelContainer
var _go: Button
var _cards: Array = []
var _scroll: ScrollContainer
var _t := 0.0
var _go_t := 0.0
var _made := Vector2.ZERO
var _panel_h := 100.0
var _big := 0                # points added to the text on a big screen

func _init(c: Campaign) -> void:
	camp = c
	ch = int(c.data.ch)
	id = str(c.chapter_meta().id)
	roads = Roads.of(id)
	_frame = FRAME.get(id, FRAME.eryx)
	_far = _frame[3] > NORTH
	_peaks = FAR_PEAKS if _far else PEAKS
	if roads.size() == 1: sel = 0
	elif Rivals.road(c, id) >= 0: his = str(c.data.wears); sel = Rivals.road(c, id)
	elif Roads.picked(c, id) >= 0: sel = Roads.picked(c, id)

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://view/glaze.gdshader")
	_bg.material = m
	add_child(_bg)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_paint)
	add_child(_over)
	_build_panel()
	resized.connect(_layout)
	_layout()

# ------------------------------------------------------------------ the side panel

func _build_panel() -> void:
	var meta := camp.chapter_meta()
	_big = 2 if get_viewport_rect().size.x > 1200.0 else 0
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.95), Color(UIKit.TERRA, 0.8), 1, 14, 16))
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	var t := UIKit.title(str(meta.n), 27)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	vb.add_child(UIKit.label(str(meta.date).split(" · ")[0], 15 + _big, UIKit.MUTED))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	_scroll.add_child(body)
	var news := UIKit.rich(17 + _big)
	news.text = Story.news(id, camp.data.flags)
	body.add_child(news)
	if his != "":
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		body.add_child(hb)
		hb.add_child(MenScreen.medal(his, 60))
		var l := MenScreen.text("%s wears the wreath, so he picks the road. %s" % [Rivals.NAMES[his], WHY[his]], 17 + _big, UIKit.GOLD)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(l)
	if roads.size() > 1:
		for i in roads.size(): body.add_child(_card(i))
	_go = UIKit.button("", _march, 21)
	_go.custom_minimum_size.y = 52
	_go.add_theme_color_override("font_color", UIKit.GOLD)
	_go.add_theme_stylebox_override("normal", UIKit.box(Color(UIKit.GLAZE2, 0.95), UIKit.GOLD, 2, 10, 10))
	vb.add_child(_go)
	_mark()

func _card(i: int) -> Control:
	var r: Dictionary = roads[i]
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 5)
	p.add_child(vb)
	var t := UIKit.title("%d.  %s" % [i + 1, r.n], 20 + _big, UIKit.CREAM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	var by := UIKit.rich(16 + _big)
	by.text = "[color=#bfae92]%s[/color]" % r.by
	vb.add_child(by)
	var ef := UIKit.rich(16 + _big)
	var rows := []
	for e: Array in Roads.effects(r): rows.append("[color=%s]%s  %s[/color]" % ["#a5dc82" if e[1] else "#f08a78", "+" if e[1] else "!", str(e[0]).trim_prefix("+")])
	ef.text = "\n".join(rows)
	vb.add_child(ef)
	p.mouse_entered.connect(func(): hover = i; _mark())
	p.mouse_exited.connect(func(): if hover == i: hover = -1; _mark())
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: pick(i))
	if his != "" and i != sel:
		p.modulate = Color(1, 1, 1, 0.45)
		p.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_cards.append(p)
	return p

func pick(i: int) -> void:
	if walking or i < 0 or i >= roads.size(): return
	if his != "": i = Rivals.road(camp, id)      # it isn't yours to pick
	if sel != i: Audio.sfx("click", Vector3.INF, -6.0)
	sel = i
	_mark()

## show which road is picked or pointed at
func _mark() -> void:
	for i in _cards.size():
		var on := i == sel
		_cards[i].add_theme_stylebox_override("panel", UIKit.box(Color("#3a2a20") if on or i == hover else Color(UIKit.GLAZE2, 0.9),
			UIKit.GOLD if on else Color(UIKit.TERRA, 0.9 if i == hover else 0.5), 2 if on else 1, 10, 12))
	if _go:
		_go.disabled = sel < 0
		_go.text = "Pick a road" if sel < 0 else "Set sail" if roads[sel].get("sea", false) else "March"

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo: return
	match e.keycode:
		KEY_1, KEY_KP_1: pick(0)
		KEY_2, KEY_KP_2: pick(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if walking: skip = true
			elif sel >= 0: _march()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if walking: skip = true; return
	# a click near a road on the map picks it
	var best := -1
	var bd := 26.0
	for i in _paths.size():
		for p: Vector2 in _paths[i]:
			var d := p.distance_to(e.position)
			if d < bd: bd = d; best = i
	if best >= 0: pick(best)

# ------------------------------------------------------------------ the march

func _march() -> void:
	if walking or sel < 0: return
	walking = true
	_go.disabled = true
	_go.text = "At sea" if roads[sel].get("sea", false) else "On the road"
	for c: Control in _cards: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Roads.take(camp, id, sel)
	camp.data.flags["map_" + id] = 1
	camp.save()
	Audio.sfx("horn" if roads[sel].get("sea", false) else "march")

func _process(d: float) -> void:
	_t += d
	if walking:
		_go_t += d * (12.0 if skip else 1.0) / (4.2 if roads.size() > 1 else 3.0)
		if _go_t >= 1.15:
			walking = false
			set_process(false)
			arrived.emit()
	_over.queue_redraw()

# ------------------------------------------------------------------ geometry

func _layout() -> void:
	if size.x < 10 or size.y < 10: return
	var wide := size.x > size.y * 1.1
	if wide:
		var pw := clampf(size.x * 0.29, 330.0, 440.0)
		_panel.position = Vector2(size.x - pw - 34, 34)
		_panel_h = size.y - 68 if roads.size() > 1 else 330.0
		_panel.size = Vector2(pw, _panel_h)
		_free = Rect2(40, 40, size.x - pw - 90, size.y - 80)
	else:
		var ph := size.y * (0.56 if roads.size() > 1 else 0.36)
		_panel.position = Vector2(12, size.y - ph - 12)
		_panel_h = ph
		_panel.size = Vector2(size.x - 24, ph)
		_free = Rect2(24, 24, size.x - 48, size.y - ph - 48)
	var kx := cos(deg_to_rad((_frame[1] + _frame[3]) * 0.5))
	_scale = minf(_free.size.x / ((_frame[2] - _frame[0]) * kx), _free.size.y / (_frame[3] - _frame[1]))
	_towns = FAR_TOWNS.filter(func(t: Array) -> bool: return _scale >= float(t[7]) and t[1] > _frame[0] and t[1] < _frame[2] and t[2] > _frame[1] and t[2] < _frame[3]) if _far else TOWNS
	_org = _free.get_center() - Vector2((_frame[0] + _frame[2]) * 0.5 * kx, -(_frame[1] + _frame[3]) * 0.5) * _scale
	if _made != size:
		_made = size
		# text wraps only once the panel has its width, and a panel never shrinks by itself
		_settle.call_deferred()
		var px := clampf(float(get_window().size.x) / maxf(size.x, 1.0), 0.5, 2.0)
		px = minf(px, 2560.0 / maxf(size.x, size.y))
		var img := Image.new()
		if img.load_svg_from_string(svg(), px) == OK: _bg.texture = ImageTexture.create_from_image(img)
	_paths.clear()
	for r: Dictionary in roads: _paths.append(_curve(r.line))
	_over.queue_redraw()

func _settle() -> void:
	var want := _panel.size.x
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree(): return
		_panel.size = Vector2(want, _panel_h)

## where a town is drawn on this map
func _town_at(t: Array) -> Vector2:
	var by: Array = ASIDE.get(id, {}).get(t[0], [0.0, 0.0])
	return at([t[1] + by[0], t[2] + by[1]])

func at(p: Array) -> Vector2:
	return _org + Vector2(float(p[0]) * cos(deg_to_rad((_frame[1] + _frame[3]) * 0.5)), -float(p[1])) * _scale

const STEPS := 14            ## points on screen from one place on a road to the next

## how much of the way is behind you at point n of the path
func _share(path: PackedVector2Array, n: int) -> float:
	var total := 0.0
	var part := 0.0
	for i in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		total += d
		if i < n: part += d
	return part / maxf(total, 1.0)

## a road's points as a smooth line on screen
func _curve(line: Array) -> PackedVector2Array:
	var pts := []
	for p: Array in line: pts.append(at(p))
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for j in STEPS: out.append(b.cubic_interpolate(c, a, d, j / float(STEPS)))
	out.append(pts[-1])
	return out

## coast points between the ones in the list, a little ragged, the same every time. A stretch that is nowhere near the window
## stays as straight as it is written, so a long coast costs only what can be seen of it
func _rough(line: Array, closed := true) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p: Array in line: pts.append(at(p))
	var step := 7.0
	var win := Rect2(Vector2.ZERO, size).grow(150.0)
	for pass_ in 6:
		var more := false
		var out := PackedVector2Array()
		var n := pts.size()
		for i in (n if closed else n - 1):
			var a := pts[i]
			var b := pts[(i + 1) % n]
			out.append(a)
			var len := a.distance_to(b)
			if len > step * 2.0 and Rect2(a, Vector2.ZERO).expand(b).grow(1.0).intersects(win):
				var h := fposmod(sin((a.x - _org.x) / _scale * 917.3 + (a.y - _org.y) / _scale * 1531.7 + pass_ * 7.1) * 43758.5, 1.0) - 0.5
				out.append((a + b) * 0.5 + (b - a).orthogonal() * h * 0.28)
				more = true
		if not closed: out.append(pts[n - 1])
		pts = out
		if not more: break
	return pts

static func _d(pts: PackedVector2Array, closed := true) -> String:
	var s := PackedStringArray()
	for i in pts.size(): s.append("%s%.1f %.1f" % ["M" if i == 0 else "L", pts[i].x, pts[i].y])
	return " ".join(s) + (" Z" if closed else "")

# ------------------------------------------------------------------ the painting

func svg() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 322
	var w := size.x
	var h := size.y
	var coasts := [SICILY, AFRICA] + ISLES
	if _far: coasts += [ITALY, EPIRUS] + FAR_ISLES
	var lands := []
	var boxes: Array[Rect2] = []      # round each of them, to be quick about what stands on which
	for coast: Array in coasts:
		var pts := _rough(coast)
		var box := Rect2(pts[0], Vector2.ZERO)
		for p in pts: box = box.expand(p)
		if not box.grow(150.0).intersects(Rect2(0, 0, size.x, size.y)): continue
		lands.append(pts)
		boxes.append(box)
	var all := ""
	for l: PackedVector2Array in lands: all += _d(l) + " "
	var u := clampf(minf(w, h) / 900.0, 0.6, 1.4)
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">' % [w, h, w, h]
	s += '<defs><clipPath id="land"><path d="%s"/></clipPath></defs>' % all
	s += '<rect width="%d" height="%d" fill="%s"/>' % [w, h, K]
	# the sea: rows of little running waves in thin clay
	var y := 20.0
	var row := 0
	while y < h:
		var x := -20.0 + (row % 2) * 46.0 * u
		while x < w:
			if rng.randf() < 0.62:
				var q := Vector2(x + rng.randf_range(-9, 9), y + rng.randf_range(-5, 5))
				s += '<path d="M %.1f %.1f q %.1f %.1f %.1f 0 q %.1f %.1f %.1f 0" fill="none" stroke="%s" stroke-opacity="%.2f" stroke-width="%.1f" stroke-linecap="round"/>' % [
					q.x, q.y, 6 * u, -7 * u, 12 * u, 6 * u, -7 * u, 12 * u, T, rng.randf_range(0.16, 0.34), 1.5 * u]
			x += 92.0 * u
		y += 30.0 * u
		row += 1
	# ripples along the shore, then the land itself
	for b: Array in [[44, 0.22, 41.4], [29, 0.34, 26.0], [15, 0.55, 11.4]]:
		s += '<path d="%s" fill="none" stroke="%s" stroke-opacity="%.2f" stroke-width="%.1f" stroke-linejoin="round"/>' % [all, T, b[1], b[0] * u]
		s += '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [all, K, b[2] * u]
	s += '<path d="%s" fill="%s"/>' % [all, T]
	s += '<g clip-path="url(#land)">'
	s += '<path d="%s" fill="none" stroke="%s" stroke-opacity="0.55" stroke-width="%.1f" stroke-linejoin="round"/>' % [all, T2, 30 * u]
	s += '<path d="%s" fill="none" stroke="%s" stroke-opacity="0.6" stroke-width="%.1f" stroke-linejoin="round"/>' % [all, T2, 14 * u]
	# worn patches in the clay
	for i in 46:
		var c := Vector2(rng.randf() * w, rng.randf() * h)
		s += '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="%.0f" fill="%s" fill-opacity="0.16"/>' % [c.x, c.y, rng.randf_range(40, 130) * u, rng.randf_range(16, 50) * u, T3 if i % 3 else T2]
	for r: Array in FAR_RIVERS if _far else RIVERS:
		var d := _d(_rough(r, false), false)
		s += '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % [d, K, 4.6 * u]
		s += '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % [d, T3, 1.3 * u]
	s += '</g>'
	var lakes := [] if _far else LAKES      # too small to see from this far up
	for l: Array in lakes:
		s += '<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [_d(_rough(l)), K, W, 1.4 * u]
	s += '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [all, W, 2.2 * u]
	# olive trees and grass, wherever there's room
	var sea_u := u
	u *= float(CLOSE.get(id, 1.0))
	var keep := []
	for t: Array in _towns: keep.append([_town_at(t), 40.0 * u])
	for p: Array in _peaks: keep.append([at([p[0], p[1]]), 34.0 * u * p[2]])
	for r: Dictionary in roads:
		for p in _curve(r.line): keep.append([p, 20.0 * u])
	for l: Array in lakes:
		for p in _rough(l): keep.append([p, 16.0 * u])
	var ponds := []
	for l: Array in lakes: ponds.append(_rough(l))
	var trees := []
	for i in 420:
		var c := Vector2(rng.randf() * w, rng.randf() * h)
		var inside := false
		for j in lands.size():
			var l: PackedVector2Array = lands[j]
			if boxes[j].has_point(c) and Geometry2D.is_point_in_polygon(c, l) and Geometry2D.is_point_in_polygon(c + Vector2(16, 10) * u, l) and Geometry2D.is_point_in_polygon(c + Vector2(-16, -10) * u, l): inside = true
		for l: PackedVector2Array in ponds: if Geometry2D.is_point_in_polygon(c, l): inside = false
		if not inside: continue
		var ok := true
		for k: Array in keep: if c.distance_to(k[0]) < k[1]: ok = false; break
		if not ok: continue
		keep.append([c, 22.0 * u])
		trees.append(c)
	var draw := []
	for c: Vector2 in trees: draw.append([c.y, _tree(c, u, rng) if rng.randf() < 0.72 else _tuft(c, u)])
	for p: Array in _peaks:
		var c := at([p[0], p[1]])
		if Rect2(-60, -60, w + 120, h + 120).has_point(c): draw.append([c.y, _peak(c, u * float(p[2]), rng)])
	for t: Array in _towns:
		var c := _town_at(t)
		if Rect2(-60, -60, w + 120, h + 120).has_point(c): draw.append([c.y, _town(c, u, int(t[3]), t[0] == "Eryx")])
	draw.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in draw: s += e[1]
	s += _creatures(lands, sea_u)
	s += _meander(w, h, sea_u)
	return s + '</svg>'

static func _tree(c: Vector2, u: float, rng: RandomNumberGenerator) -> String:
	var s := '<path d="M %.1f %.1f q %.1f %.1f %.1f %.1f" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % [c.x, c.y + 7 * u, 2 * u, -5 * u, 0.0, -10 * u, K, 1.8 * u]
	for i in 5:
		var a := -PI + (i + 0.5) * PI / 5.0
		var p := c + Vector2(cos(a) * 6.5, sin(a) * 5.0 - 5.0) * u
		s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s"/>' % [p.x, p.y, rng.randf_range(2.6, 3.8) * u, 2.2 * u, K]
	return s

static func _tuft(c: Vector2, u: float) -> String:
	return '<path d="M %.1f %.1f l %.1f %.1f M %.1f %.1f l 0 %.1f M %.1f %.1f l %.1f %.1f" stroke="#8a4a22" stroke-width="%.1f" stroke-linecap="round" fill="none"/>' % [
		c.x - 1.5 * u, c.y, -3 * u, -5 * u, c.x, c.y, -7 * u, c.x + 1.5 * u, c.y, 3 * u, -5 * u, 1.3 * u]

## a mountain as the vase painters did rock: a black outline, and strokes down the shaded side
static func _peak(c: Vector2, u: float, rng: RandomNumberGenerator) -> String:
	var s := ""
	for m: Array in [[-13.0, 3.0, 0.72], [12.0, 4.0, 0.62], [0.0, 8.0, 1.0]]:
		var k: float = m[2] * u
		var b := c + Vector2(m[0], m[1]) * u
		var tip := b + Vector2(rng.randf_range(-3, 3), -32) * k
		var l := b + Vector2(-20, 0) * k
		var r := b + Vector2(21, 0) * k
		var ml := l.lerp(tip, 0.55) + Vector2(2.5, 1.5) * k
		var mr := r.lerp(tip, 0.5) + Vector2(-2.0, 2.5) * k
		s += '<path d="M %.1f %.1f Q %.1f %.1f %.1f %.1f Q %.1f %.1f %.1f %.1f Z" fill="%s"/>' % [l.x, l.y, ml.x, ml.y, tip.x, tip.y, mr.x, mr.y, r.x, r.y, T3]
		s += '<path d="M %.1f %.1f Q %.1f %.1f %.1f %.1f L %.1f %.1f Z" fill="%s"/>' % [tip.x, tip.y, mr.x, mr.y, r.x, r.y, b.x + 3 * k, b.y, T2]
		for i in 4:
			var a := tip.lerp(r, 0.2 + i * 0.2) + Vector2(-1.5, 1.0) * k
			s += '<path d="M %.1f %.1f l %.1f %.1f" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % [a.x, a.y, -3.5 * k, (12.0 - i * 2.2) * k, K, 1.2 * k]
		s += '<path d="M %.1f %.1f Q %.1f %.1f %.1f %.1f Q %.1f %.1f %.1f %.1f" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"/>' % [
			l.x, l.y, ml.x, ml.y, tip.x, tip.y, mr.x, mr.y, r.x, r.y, K, 2.2 * k]
	return s

## a town: a ring of wall with towers, bigger for bigger places. A temple front stands for a shrine
static func _town(c: Vector2, u: float, big: int, shrine := false) -> String:
	var s := ""
	var n := big + 1
	var tw := 9.0 * u
	var th := (13.0 + big * 2.0) * u
	var wd := (n - 1) * 13.0 * u
	var x0 := c.x - wd * 0.5
	if big >= 2 or shrine:
		# roofs, or a temple, behind the wall
		var tx := c.x
		var top := c.y - th - (9.0 if big < 3 else 14.0) * u
		var hw := (9.0 if big < 3 else 13.0) * u
		s += '<path d="M %.1f %.1f L %.1f %.1f L %.1f %.1f Z" fill="%s" stroke="%s" stroke-width="%.1f"/>' % [tx - hw, top, tx, top - 7 * u, tx + hw, top, W, K, 1.5 * u]
		s += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s"/>' % [tx - hw + u, top, hw * 2 - 2 * u, 20 * u, K]
		for i in 4 if big < 3 else 5:
			var px := tx - hw + 3 * u + i * (hw * 2 - 6 * u) / (3.0 if big < 3 else 4.0)
			s += '<path d="M %.1f %.1f v %.1f" stroke="%s" stroke-width="%.1f"/>' % [px, top + 1.5 * u, 16 * u, W, 2.0 * u]
	s += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="%.1f"/>' % [x0, c.y - 9 * u, wd, 11 * u, W, K, 1.6 * u]
	for i in n:
		var x := x0 + i * 13.0 * u - tw * 0.5
		s += '<path d="M %.1f %.1f v %.1f h %.1f v %.1f h %.1f v %.1f h %.1f v %.1f h %.1f v %.1f Z" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [
			x, c.y + 3 * u, -th, tw / 3, 2.5 * u, tw / 3, -2.5 * u, tw / 3, th, -tw, 0.0, W, K, 1.6 * u]
		s += '<path d="M %.1f %.1f v %.1f" stroke="%s" stroke-width="%.1f"/>' % [x + tw * 0.5, c.y - 6 * u, 3.5 * u, K, 1.8 * u]
	return s

## a few dolphins and an octopus in open water, as on the insides of drinking cups
func _creatures(lands: Array, u: float) -> String:
	var s := ""
	var spots: Array = {"landing": [[11.7, 37.0, 1], [12.55, 36.72, -1], [11.05, 37.55, 1], [12.75, 37.05, -1]], "tunis": [[10.72, 37.10, 1], [11.18, 36.55, -1], [10.45, 36.95, 1], [11.0, 36.42, -1]],
		"byrsa": [[10.42, 36.92, -1], [10.44, 36.80, 1]], "forks": [[10.6, 40.7, 1], [10.5, 38.9, 1], [16.6, 37.0, -1], [18.3, 39.0, -1], [14.3, 39.1, -1]], "luceria": [[16.12, 41.75, -1], [14.25, 40.62, 1]], "vesuvius": [[13.95, 40.62, 1], [14.62, 40.50, -1]], "rome": [[12.55, 41.05, 1], [13.45, 40.82, -1]]}.get(id, [[12.28, 37.62, 1], [12.52, 37.30, -1], [12.32, 38.16, 1], [12.20, 37.45, -1]])
	for p: Array in spots:
		var c := at(p)
		var clear := true
		for l: PackedVector2Array in lands:
			for o in [Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0)]: if Geometry2D.is_point_in_polygon(c + o * u, l): clear = false
		if not clear: continue
		s += '<g transform="translate(%.1f %.1f) scale(%.2f %.2f)">' % [c.x, c.y, p[2] * u * 1.15, u * 1.15]
		s += '<path d="M -30 8 C -24 -8 -4 -18 14 -8 C 20 -8 26 -5 31 -2 C 27 1 22 2 17 1 C 10 6 -8 0 -20 9 C -20 14 -23 18 -28 19 C -28 15 -29 13 -31 12 C -34 13 -38 12 -41 9 C -37 7 -33 7 -30 8 Z" fill="%s"/>' % T
		s += '<path d="M -4 -13 C -2 -20 -9 -23 -13 -23 C -11 -19 -12 -14 -13 -10 Z" fill="%s"/>' % T
		s += '<path d="M -20 7 C -8 -3 8 1 18 -1" fill="none" stroke="%s" stroke-width="1.6"/><circle cx="17" cy="-4.4" r="1.7" fill="%s"/>' % [K, K]
		s += '</g>'
	return s

## the running key around the edge
static func _meander(w: float, h: float, u: float) -> String:
	var g := 4.0 * u          # one step of the key
	var b := g * 6.0
	var s := '<rect x="0" y="0" width="{w}" height="{b}" fill="{t}"/><rect x="0" y="{y}" width="{w}" height="{b}" fill="{t}"/><rect x="0" y="0" width="{b}" height="{h}" fill="{t}"/><rect x="{x}" y="0" width="{b}" height="{h}" fill="{t}"/>'.format({
		"w": w, "h": h, "b": b, "t": T, "x": w - b, "y": h - b})
	var key := func(x: float, y: float, len: float, down: bool) -> String:
		var n := int(len / (g * 6.0))
		var k := len / (n * g * 6.0)
		var d := ""
		for i in n:
			for q: Array in [[0, 5], [0, 1], [5, 1], [5, 4], [2, 4], [2, 3], [3.5, 3], [2, 3], [2, 4], [5, 4], [5, 5], [6, 5]]:
				var a: float = (i * 6.0 + q[0]) * g * k
				var c: float = q[1] * g
				var v := Vector2(x + c, y + a) if down else Vector2(x + a, y + c)
				d += "%s%.1f %.1f " % ["M" if d == "" else "L", v.x, v.y]
		return '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f"/>' % [d, K, g * 0.62]
	s += key.call(b, 0.0, w - b * 2, false) + key.call(b, h - b, w - b * 2, false) + key.call(0.0, b, h - b * 2, true) + key.call(w - b, b, h - b * 2, true)
	for c in [Vector2(0, 0), Vector2(w - b, 0), Vector2(0, h - b), Vector2(w - b, h - b)]:
		s += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s"/><circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % [c.x, c.y, b, b, K, c.x + b / 2, c.y + b / 2, b * 0.26, T]
	s += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="none" stroke="%s" stroke-width="%.1f"/>' % [b, b, w - b * 2, h - b * 2, W, 1.4 * u]
	return s

# ------------------------------------------------------------------ names, roads and the army

func _text(p: Vector2, t: String, px: int, col: Color, side := "c", ol := 6) -> void:
	var f := UIKit.title_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var q := p
	if side == "c": q.x -= w * 0.5
	elif side == "w": q.x -= w
	_over.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ol, Color(UIKit.GLAZE, 0.92))
	_over.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _paint() -> void:
	if _paths.is_empty(): return
	var u := clampf(minf(size.x, size.y) / 900.0, 0.6, 1.4)
	for s: Array in FAR_SEAS if _far else SEAS:
		var p := at([s[1], s[2]])
		if _free.grow(-60 * u).has_point(p): _text(p, s[0], int(22 * u), Color(UIKit.TERRA, 0.85), "c", 0)
	for i in _paths.size(): _road(i, u)
	# towns: whose they are now, and their names
	for t: Array in _towns:
		var p := _town_at(t)
		if not _free.grow(10).has_point(p): continue
		var ours: bool = ch >= int(t[5])
		var big := int(t[3])
		var z := u * float(CLOSE.get(id, 1.0))
		var hgt := (24.0 + big * 7.0) * z
		var col := UIKit.GOLD if ours else UIKit.RED if t[4] in ["car", "rom"] else UIKit.CREAM
		# a pennon over the town: gold for the king, red for Carthage and Rome, white for nobody's
		var top := p + Vector2(0, -hgt - 12 * z)
		var fl := sin(_t * 2.6 + p.x) * 2.0 * z
		_over.draw_line(p + Vector2(0, -hgt + 6 * z), top, Color(UIKit.GLAZE), 2.4 * z, true)
		var pen := PackedVector2Array([top, top + Vector2(17 * z, 4 * z + fl), top + Vector2(0, 9 * z)])
		_over.draw_colored_polygon(pen, col)
		_over.draw_polyline(PackedVector2Array([pen[0], pen[1], pen[2]]), Color(UIKit.GLAZE), 1.4 * z, true)
		var px := int([0, 15, 18, 22][big] * z)
		var hw := (big * 6.5 + 10.0) * z
		match str(t[6]):
			"low": _text(p + Vector2(0, 29 * z + px), t[0], px, UIKit.CREAM)      # clear of the ships in the harbour
			"s": _text(p + Vector2(0, 8 * z + px), t[0], px, UIKit.CREAM)
			"n": _text(p + Vector2(0, -hgt - 18 * z), t[0], px, UIKit.CREAM)
			"e": _text(p + Vector2(hw, 2 * z), t[0], px, UIKit.CREAM, "e")
			"w": _text(p + Vector2(-hw, 2 * z), t[0], px, UIKit.CREAM, "w")
	# the fields already won, and the next one
	var won := []
	for i in mini(ch, Campaign.CHAPTERS.size()):
		var c: Dictionary = Campaign.CHAPTERS[i]
		var p := at(Roads.AT[c.id])
		# from far up the fields of western Sicily are on top of each other, and one wreath does for the lot
		if _far and won.any(func(q: Vector2) -> bool: return q.distance_to(p) < 34.0 * u): continue
		won.append(p)
		if _free.has_point(p): _won(p, u)
	var goal := at(Roads.AT[id])
	var k := 0.5 + 0.5 * sin(_t * 3.2)
	_over.draw_arc(goal, (15 + 6 * k) * u, 0, TAU, 40, Color(UIKit.RED, 0.9 - 0.5 * k), 3.0 * u, true)
	_swords(goal, u * 1.1, UIKit.CREAM)
	# the army, where it stands or on its way
	var path: PackedVector2Array = _paths[maxi(sel, 0)]
	var a := clampf(_go_t, 0.0, 1.0)
	var pos := _along(path, a * a * (3.0 - 2.0 * a))
	var r: Dictionary = roads[maxi(sel, 0)]
	var sea: bool = r.get("sea", false)
	if sea and r.has("ashore"): sea = a * a * (3.0 - 2.0 * a) < _share(path, int(r.ashore) * STEPS)
	if sea: _ship(pos[0], pos[1], u)
	else: _shield(pos[0] + Vector2(0, -absf(sin(_go_t * 60.0)) * 3.0 * u if walking and a < 1.0 else 0.0), u)

func _along(path: PackedVector2Array, f: float) -> Array:
	var total := 0.0
	for i in path.size() - 1: total += path[i].distance_to(path[i + 1])
	var want := total * f
	for i in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		if want <= d and d > 0.0: return [path[i].lerp(path[i + 1], want / d), (path[i + 1] - path[i]).normalized()]
		want -= d
	return [path[-1], (path[-1] - path[-2]).normalized()]

func _road(i: int, u: float) -> void:
	var path: PackedVector2Array = _paths[i]
	var shut := his != "" and i != sel
	var on := i == sel or (i == hover and not shut)
	var col := Color(UIKit.GOLD if on else UIKit.CREAM, 1.0 if on else 0.62)
	if walking and i != sel: col.a = 0.18
	elif shut: col.a = 0.3
	var wd := (4.6 if on else 3.2) * u
	var dash := 13.0 * u
	var run := 0.0
	var total := 0.0
	for j in path.size() - 1: total += path[j].distance_to(path[j + 1])
	var gone := 0.0
	if walking or _go_t > 0.0:
		var a := clampf(_go_t, 0.0, 1.0)
		if i == sel: gone = total * a * a * (3.0 - 2.0 * a)
	# short strokes laid along the line, with a dark edge so they show on clay and on glaze
	var s := 0.0
	var marks := []
	while s < total:
		marks.append([s, minf(s + dash, total)])
		s += dash * 1.75
	for pass_ in 2:
		for m: Array in marks:
			var a: Vector2 = _along(path, m[0] / total)[0]
			var b: Vector2 = _along(path, m[1] / total)[0]
			if pass_ == 0: _over.draw_line(a, b, Color(UIKit.GLAZE, col.a * 0.9), wd + 4.0 * u, true)
			else: _over.draw_line(a, b, col, wd, true)
	if gone > 1.0:
		var pts := PackedVector2Array()
		for j in 41:
			pts.append(_along(path, gone / total * j / 40.0)[0])
		_over.draw_polyline(pts, UIKit.GOLD, 5.0 * u, true)
	if roads.size() > 1:
		var p: Vector2 = _along(path, float(roads[i].get("tag", 0.5)))[0]
		if his != "" and i == sel:
			# his face on it, and the wreath that gives him the say
			_over.draw_circle(p, 33.0 * u, UIKit.GOLD, true, -1.0, true)
			_over.draw_texture_rect(Portraits.texture(his, 128), Rect2(p - Vector2.ONE * 30.0 * u, Vector2.ONE * 60.0 * u), false)
			_over.draw_texture_rect(Portraits.wreath(), Rect2(p + Vector2(10, -42) * u, Vector2.ONE * 30.0 * u), false)
			return
		_over.draw_circle(p, 15.0 * u, UIKit.GLAZE, true, -1.0, true)
		_over.draw_arc(p, 15.0 * u, 0, TAU, 32, col, 2.4 * u, true)
		var f := UIKit.title_font
		var px := int(19 * u)
		var tw := f.get_string_size(str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_over.draw_string(f, p + Vector2(-tw * 0.5, px * 0.35), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

## a field won: a laurel wreath
func _won(p: Vector2, u: float) -> void:
	_over.draw_circle(p, 15 * u, Color(UIKit.GLAZE, 0.9), true, -1.0, true)
	for side in [-1.0, 1.0]:
		for i in 6:
			var a: float = PI * 0.5 + side * (0.35 + i * 0.42)
			var c := p + Vector2(cos(a), sin(a)) * 10.5 * u
			var t := Vector2(cos(a + side * 1.15), sin(a + side * 1.15))
			var n := t.orthogonal()
			_over.draw_colored_polygon(PackedVector2Array([c - t * 4.6 * u, c + n * 2.3 * u, c + t * 5.4 * u, c - n * 2.3 * u]), UIKit.GOLD)

func _swords(p: Vector2, u: float, col: Color) -> void:
	for s in [-1.0, 1.0]:
		var d := Vector2(s * 0.72, -0.72)
		for w: Array in [[6.0, UIKit.GLAZE], [2.8, col]]:
			_over.draw_line(p - d * 9 * u, p + d * 12 * u, w[1], w[0] * u, true)
			var g := p - d * 4.5 * u
			_over.draw_line(g - d.orthogonal() * 4.5 * u, g + d.orthogonal() * 4.5 * u, w[1], w[0] * u, true)

## the army on land: a round shield with the sixteen-rayed star of Macedon
func _shield(p: Vector2, u: float) -> void:
	var r := 19.0 * u
	_over.draw_circle(p + Vector2(0, 3 * u), r + 2 * u, Color(0, 0, 0, 0.35), true, -1.0, true)
	_over.draw_circle(p, r, UIKit.GLAZE, true, -1.0, true)
	_over.draw_arc(p, r, 0, TAU, 40, UIKit.GOLD, 2.8 * u, true)
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector2(sin(a), -cos(a))
		var len := (14.5 if i % 2 == 0 else 10.5) * u
		_over.draw_colored_polygon(PackedVector2Array([p + d * 4.5 * u + d.orthogonal() * 1.7 * u, p + d * len, p + d * 4.5 * u - d.orthogonal() * 1.7 * u]), UIKit.GOLD)
	_over.draw_circle(p, 3.6 * u, UIKit.GOLD, true, -1.0, true)

## the army at sea: a trireme in profile, the way they face each other round the rim of a cup
func _ship(p: Vector2, dir: Vector2, u: float) -> void:
	var f := -1.0 if dir.x < 0.0 else 1.0
	var bob := sin(_t * 2.2) * 2.0 * u
	var at_ := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y) * u * 1.25 + Vector2(0, bob)
	var hull := PackedVector2Array()
	for q: Array in [[-30, -14], [-26, -5], [-18, 0], [18, 0], [30, 3], [38, 3], [30, 7], [20, 10], [-16, 10], [-25, 6], [-31, -2], [-35, -13]]: hull.append(at_.call(q[0], q[1]))
	var sail := PackedVector2Array()
	for q: Array in [[-12, -34], [12, -34], [16, -20], [12, -9], [-10, -9], [-6, -21]]: sail.append(at_.call(q[0], q[1]))
	var ring := hull.duplicate(); ring.append(hull[0])
	_over.draw_polyline(ring, UIKit.GLAZE, 7.0 * u, true)
	_over.draw_line(at_.call(0, 2), at_.call(0, -39), UIKit.GLAZE, 6.0 * u, true)
	_over.draw_line(at_.call(0, 2), at_.call(0, -39), UIKit.CREAM, 2.4 * u, true)
	_over.draw_colored_polygon(sail, UIKit.CREAM)
	_over.draw_polyline(PackedVector2Array([sail[0], sail[1]]), UIKit.GLAZE, 2.0 * u, true)
	_over.draw_colored_polygon(hull, UIKit.GOLD)
	for i in 9:
		var sw := sin(_t * 3.4) * 4.0
		_over.draw_line(at_.call(-16 + i * 4.4, 5), at_.call(-20 + i * 4.4 + sw, 17), UIKit.GOLD, 1.7 * u, true)
	_over.draw_circle(at_.call(26, 3.6), 1.9 * u, UIKit.GLAZE, true, -1.0, true)
