pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

/* Built-in vector micro-glyphs so core controls stay functional without optional Natiru.Icons.
 * Geometry is authored once in a 24-unit box and instantiated per kind through a single Loader so an
 * instance only pays for the Shape of its active kind */
Item {
    id: root

    enum Kind {
        Close,
        Eye,
        EyeOff,
        ChevronDown,
        ChevronLeft,
        ChevronRight,
        Check,
        Calendar,
        Clock,
        Info,
        Alert,
        Search,
        Plus,
        Sort,
        File,
        Image,
        ResizeGrip,
        Panel
    }

    property int kind: MicroGlyph.Close
    property int size: 13
    property color color: Theme.textColor
    property real strokeWidth: -1

    readonly property real _s: root.size / 24.0
    readonly property real _stroke: root.strokeWidth > 0 ? root.strokeWidth : Math.max(1.35, 1.75 * root._s)
    // Check, info and alert marks read heavier than the 1.75 grid strokes
    readonly property real _boldStroke: root.strokeWidth > 0 ? root.strokeWidth : Math.max(1.5, 2.0 * root._s)
    readonly property real _gripStroke: root.strokeWidth > 0 ? root.strokeWidth : Math.max(1.0, 1.25 * Math.sqrt(root._s))

    implicitWidth: root.size
    implicitHeight: root.size
    Accessible.ignored: true

    Loader {
        width: root.size
        height: root.size
        anchors.centerIn: parent
        sourceComponent: {
            switch (root.kind) {
            case MicroGlyph.Close:
                return closeGlyph;
            case MicroGlyph.Eye:
            case MicroGlyph.EyeOff:
                return eyeGlyph;
            case MicroGlyph.ChevronDown:
                return chevronDownGlyph;
            case MicroGlyph.ChevronLeft:
                return chevronLeftGlyph;
            case MicroGlyph.ChevronRight:
                return chevronRightGlyph;
            case MicroGlyph.Check:
                return checkGlyph;
            case MicroGlyph.Calendar:
                return calendarGlyph;
            case MicroGlyph.Clock:
                return clockGlyph;
            case MicroGlyph.Info:
                return infoGlyph;
            case MicroGlyph.Alert:
                return alertGlyph;
            case MicroGlyph.Search:
                return searchGlyph;
            case MicroGlyph.Plus:
                return plusGlyph;
            case MicroGlyph.Sort:
                return sortGlyph;
            case MicroGlyph.File:
                return fileGlyph;
            case MicroGlyph.Image:
                return imageGlyph;
            case MicroGlyph.ResizeGrip:
                return resizeGripGlyph;
            case MicroGlyph.Panel:
                return panelGlyph;
            }
            return null;
        }
    }

    Component {
        id: closeGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 6.5 * root._s; y: 6.5 * root._s }
                PathLine { x: 17.5 * root._s; y: 17.5 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 17.5 * root._s; y: 6.5 * root._s }
                PathLine { x: 6.5 * root._s; y: 17.5 * root._s }
            }
        }
    }

    Component {
        id: eyeGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 2.5 * root._s; y: 12 * root._s }
                PathCubic {
                    x: 21.5 * root._s
                    y: 12 * root._s
                    control1X: 5.5 * root._s
                    control1Y: 5.2 * root._s
                    control2X: 18.5 * root._s
                    control2Y: 5.2 * root._s
                }
                PathCubic {
                    x: 2.5 * root._s
                    y: 12 * root._s
                    control1X: 18.5 * root._s
                    control1Y: 18.8 * root._s
                    control2X: 5.5 * root._s
                    control2Y: 18.8 * root._s
                }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"

                PathAngleArc {
                    centerX: 12 * root._s
                    centerY: 12 * root._s
                    radiusX: 2.8 * root._s
                    radiusY: 2.8 * root._s
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            ShapePath {
                strokeColor: root.kind === MicroGlyph.EyeOff ? root.color : "transparent"
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 3.5 * root._s; y: 3.5 * root._s }
                PathLine { x: 20.5 * root._s; y: 20.5 * root._s }
            }
        }
    }

    Component {
        id: chevronDownGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 6 * root._s; y: 9 * root._s }
                PathLine { x: 12 * root._s; y: 15 * root._s }
                PathLine { x: 18 * root._s; y: 9 * root._s }
            }
        }
    }

    Component {
        id: chevronLeftGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 15 * root._s; y: 6 * root._s }
                PathLine { x: 9 * root._s; y: 12 * root._s }
                PathLine { x: 15 * root._s; y: 18 * root._s }
            }
        }
    }

    Component {
        id: chevronRightGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 9 * root._s; y: 6 * root._s }
                PathLine { x: 15 * root._s; y: 12 * root._s }
                PathLine { x: 9 * root._s; y: 18 * root._s }
            }
        }
    }

    Component {
        id: checkGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._boldStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 5 * root._s; y: 12.5 * root._s }
                PathLine { x: 9.8 * root._s; y: 17.2 * root._s }
                PathLine { x: 19 * root._s; y: 7.5 * root._s }
            }
        }
    }

    Component {
        id: calendarGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: "M " + (5 * root._s) + " " + (5 * root._s)
                        + " H " + (19 * root._s)
                        + " A " + (2 * root._s) + " " + (2 * root._s) + " 0 0 1 " + (21 * root._s) + " " + (7 * root._s)
                        + " V " + (19 * root._s)
                        + " A " + (2 * root._s) + " " + (2 * root._s) + " 0 0 1 " + (19 * root._s) + " " + (21 * root._s)
                        + " H " + (5 * root._s)
                        + " A " + (2 * root._s) + " " + (2 * root._s) + " 0 0 1 " + (3 * root._s) + " " + (19 * root._s)
                        + " V " + (7 * root._s)
                        + " A " + (2 * root._s) + " " + (2 * root._s) + " 0 0 1 " + (5 * root._s) + " " + (5 * root._s)
                        + " Z"
                }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 8 * root._s; y: 2.5 * root._s }
                PathLine { x: 8 * root._s; y: 6 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 16 * root._s; y: 2.5 * root._s }
                PathLine { x: 16 * root._s; y: 6 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"

                PathMove { x: 3 * root._s; y: 10 * root._s }
                PathLine { x: 21 * root._s; y: 10 * root._s }
            }
        }
    }

    Component {
        id: clockGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"

                PathAngleArc {
                    centerX: 12 * root._s
                    centerY: 12 * root._s
                    radiusX: 9 * root._s
                    radiusY: 9 * root._s
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 12 * root._s; y: 7 * root._s }
                PathLine { x: 12 * root._s; y: 12 * root._s }
                PathLine { x: 15.5 * root._s; y: 14 * root._s }
            }
        }
    }

    Component {
        id: infoGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._boldStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 12 * root._s; y: 10.5 * root._s }
                PathLine { x: 12 * root._s; y: 17.5 * root._s }
            }

            ShapePath {
                fillColor: root.color
                strokeColor: "transparent"
                strokeWidth: -1

                PathAngleArc {
                    centerX: 12 * root._s
                    centerY: 6.5 * root._s
                    radiusX: Math.max(1.0, 1.3 * root._s)
                    radiusY: Math.max(1.0, 1.3 * root._s)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    Component {
        id: alertGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._boldStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 12 * root._s; y: 6.0 * root._s }
                PathLine { x: 12 * root._s; y: 13.5 * root._s }
            }

            ShapePath {
                fillColor: root.color
                strokeColor: "transparent"
                strokeWidth: -1

                PathAngleArc {
                    centerX: 12 * root._s
                    centerY: 17.5 * root._s
                    radiusX: Math.max(1.0, 1.3 * root._s)
                    radiusY: Math.max(1.0, 1.3 * root._s)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    Component {
        id: searchGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"

                PathAngleArc {
                    centerX: 10.8 * root._s
                    centerY: 10.8 * root._s
                    radiusX: 7.2 * root._s
                    radiusY: 7.2 * root._s
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 16.2 * root._s; y: 16.2 * root._s }
                PathLine { x: 20.8 * root._s; y: 20.8 * root._s }
            }
        }
    }

    Component {
        id: plusGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 12 * root._s; y: 5 * root._s }
                PathLine { x: 12 * root._s; y: 19 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 5 * root._s; y: 12 * root._s }
                PathLine { x: 19 * root._s; y: 12 * root._s }
            }
        }
    }

    Component {
        id: sortGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 7 * root._s; y: 9 * root._s }
                PathLine { x: 12 * root._s; y: 4 * root._s }
                PathLine { x: 17 * root._s; y: 9 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 7 * root._s; y: 15 * root._s }
                PathLine { x: 12 * root._s; y: 20 * root._s }
                PathLine { x: 17 * root._s; y: 15 * root._s }
            }
        }
    }

    Component {
        id: fileGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 13 * root._s; y: 3.5 * root._s }
                PathLine { x: 6.5 * root._s; y: 3.5 * root._s }
                PathLine { x: 6.5 * root._s; y: 20.5 * root._s }
                PathLine { x: 17.5 * root._s; y: 20.5 * root._s }
                PathLine { x: 17.5 * root._s; y: 8 * root._s }
                PathLine { x: 13 * root._s; y: 3.5 * root._s }
                PathLine { x: 13 * root._s; y: 8 * root._s }
                PathLine { x: 17.5 * root._s; y: 8 * root._s }
            }
        }
    }

    Component {
        id: imageGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 5 * root._s; y: 4.5 * root._s }
                PathLine { x: 19 * root._s; y: 4.5 * root._s }
                PathLine { x: 19 * root._s; y: 19.5 * root._s }
                PathLine { x: 5 * root._s; y: 19.5 * root._s }
                PathLine { x: 5 * root._s; y: 4.5 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMove { x: 6.5 * root._s; y: 16 * root._s }
                PathLine { x: 10 * root._s; y: 12.5 * root._s }
                PathLine { x: 13 * root._s; y: 15 * root._s }
                PathLine { x: 15.5 * root._s; y: 12.5 * root._s }
                PathLine { x: 17.5 * root._s; y: 14.5 * root._s }
            }

            ShapePath {
                fillColor: root.color
                strokeColor: "transparent"
                strokeWidth: -1

                PathAngleArc {
                    centerX: 15 * root._s
                    centerY: 8.5 * root._s
                    radiusX: Math.max(1.0, 1.1 * root._s)
                    radiusY: Math.max(1.0, 1.1 * root._s)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    Component {
        id: panelGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: "M " + (5.8 * root._s) + " " + (4.5 * root._s)
                        + " H " + (18.2 * root._s)
                        + " A " + (2.2 * root._s) + " " + (2.2 * root._s) + " 0 0 1 " + (20.4 * root._s) + " " + (6.7 * root._s)
                        + " V " + (17.3 * root._s)
                        + " A " + (2.2 * root._s) + " " + (2.2 * root._s) + " 0 0 1 " + (18.2 * root._s) + " " + (19.5 * root._s)
                        + " H " + (5.8 * root._s)
                        + " A " + (2.2 * root._s) + " " + (2.2 * root._s) + " 0 0 1 " + (3.6 * root._s) + " " + (17.3 * root._s)
                        + " V " + (6.7 * root._s)
                        + " A " + (2.2 * root._s) + " " + (2.2 * root._s) + " 0 0 1 " + (5.8 * root._s) + " " + (4.5 * root._s)
                        + " Z"
                }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._stroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 9.4 * root._s; y: 4.5 * root._s }
                PathLine { x: 9.4 * root._s; y: 19.5 * root._s }
            }
        }
    }

    Component {
        id: resizeGripGlyph

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._gripStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 20 * root._s; y: 4 * root._s }
                PathLine { x: 4 * root._s; y: 20 * root._s }
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root._gripStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathMove { x: 20 * root._s; y: 12 * root._s }
                PathLine { x: 12 * root._s; y: 20 * root._s }
            }
        }
    }
}
