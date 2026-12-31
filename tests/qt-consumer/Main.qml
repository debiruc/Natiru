pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core
import Natiru.Components as N

N.Button {
    variant: N.Button.Primary
    loading: true
    text: Theme.fontFamily
}
