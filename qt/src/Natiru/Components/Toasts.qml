pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

// App-wide notification event bus; mount a ToastHost inside your Window to render queued toasts
QtObject {
    id: root

    readonly property int _neutral: Toast.Neutral
    readonly property int _info: Toast.Info
    readonly property int _success: Toast.Success
    readonly property int _warn: Toast.Warn
    readonly property int _danger: Toast.Danger

    property int _nextId: 1

    signal pushed(var entry)
    signal dismissed(int toastId)
    signal cleared()

    function _emit(tone, title, description, options): int {
        const id = root._nextId++;
        const opts = options && typeof options === "object" ? options : {};
        root.pushed({
            id: id,
            tone: tone,
            title: String(title || ""),
            description: String(description || ""),
            iconCode: opts.iconCode !== undefined ? Number(opts.iconCode) : 0,
            iconSource: opts.iconSource !== undefined ? opts.iconSource : "",
            actionText: opts.actionText !== undefined ? String(opts.actionText) : "",
            onAction: typeof opts.onAction === "function" ? opts.onAction : null,
            closable: opts.closable !== undefined ? Boolean(opts.closable) : true,
            duration: opts.duration !== undefined ? Number(opts.duration) : 4000,
            showProgress: opts.showProgress !== undefined ? Boolean(opts.showProgress) : false
        });
        return id;
    }

    function show(title, description, options): int {
        return root._emit(root._neutral, title, description, options);
    }

    function info(title, description, options): int {
        return root._emit(root._info, title, description, options);
    }

    function success(title, description, options): int {
        return root._emit(root._success, title, description, options);
    }

    function warn(title, description, options): int {
        return root._emit(root._warn, title, description, options);
    }

    function error(title, description, options): int {
        return root._emit(root._danger, title, description, options);
    }

    function dismiss(toastId: int) {
        root.dismissed(toastId);
    }

    function clear() {
        root.cleared();
    }
}
