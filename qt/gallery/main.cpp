#include <QAnimationDriver>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QHoverEvent>
#include <QImage>
#include <QMetaObject>
#include <QMouseEvent>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTimer>

#include "Natiru/Core/Theme.h"

namespace
{

QString ArgValue(const QStringList& args, const QString& flag)
{
    const qsizetype idx = args.indexOf(flag);
    return (idx >= 0 && idx + 1 < args.size()) ? args.at(idx + 1) : QString();
}

class OffscreenAnimationDriver final : public QAnimationDriver
{
public:
    explicit OffscreenAnimationDriver(QObject* parent = nullptr) : QAnimationDriver(parent) { m_elapsed.start(); }

    qint64 elapsed() const override { return m_elapsed.elapsed(); }
    void step()
    {
        if (!isRunning()) start();
        advance();
    }

private:
    QElapsedTimer m_elapsed;
};

} // namespace

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);

    // Distance-field text stays consistent at fractional Windows DPI scales
    QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);

    QQmlApplicationEngine engine;
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    const QStringList args = app.arguments();
    const bool noActivate = args.contains(QStringLiteral("--no-activate"));
    const QString modeArg = ArgValue(args, QStringLiteral("--mode"));
    const QString accentArg = ArgValue(args, QStringLiteral("--accent"));
    const QString presetArg = ArgValue(args, QStringLiteral("--preset"));
    const QString pageArg = ArgValue(args, QStringLiteral("--page"));
    const QString focusArg = ArgValue(args, QStringLiteral("--focus"));
    const QString openArg = ArgValue(args, QStringLiteral("--open"));
    const QString hoverArg = ArgValue(args, QStringLiteral("--hover"));
    const QString scrollArg = ArgValue(args, QStringLiteral("--scroll"));
    const QString screenshotPath = ArgValue(args, QStringLiteral("--screenshot"));

    if (!modeArg.isEmpty() || !accentArg.isEmpty() || !presetArg.isEmpty())
    {
        if (auto* theme = engine.singletonInstance<natiru::Theme*>("Natiru.Core", "Theme"))
        {
            if (modeArg == QLatin1String("light")) theme->SetMode(natiru::Theme::Light);
            else if (modeArg == QLatin1String("dark")) theme->SetMode(natiru::Theme::Dark);
            else if (modeArg == QLatin1String("system")) theme->SetMode(natiru::Theme::System);

            if (!accentArg.isEmpty()) theme->SetAccent(accentArg);
            if (!presetArg.isEmpty()) theme->applyPreset(presetArg);
        }
    }

    engine.loadFromModule("NatiruGallery", "Main");
    if (engine.rootObjects().isEmpty()) return -1;

    auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().constFirst());
    if (window)
    {
        if (!pageArg.isEmpty()) window->setProperty("activePage", pageArg);
        if (noActivate) window->setFlag(Qt::WindowDoesNotAcceptFocus, true);
#ifdef __EMSCRIPTEN__
        window->showFullScreen();
#else
        window->show();
#endif
    }

    auto runActions = [window, focusArg, openArg, scrollArg]() {
        if (!scrollArg.isEmpty())
        {
            bool ok = false;
            const double y = scrollArg.toDouble(&ok);
            if (ok)
            {
                if (auto* flick = window->findChild<QQuickItem*>(QStringLiteral("pageFlick")))
                    flick->setProperty("contentY", y);
            }
        }
        if (!focusArg.isEmpty())
        {
            if (auto* target = window->findChild<QQuickItem*>(focusArg))
            {
                if (!QMetaObject::invokeMethod(target, "focusInput"))
                    target->forceActiveFocus(Qt::MouseFocusReason);
            }
        }
        if (!openArg.isEmpty())
        {
            if (auto* target = window->findChild<QObject*>(openArg))
                QMetaObject::invokeMethod(target, "open");
        }
    };

    auto sendHover = [window, hoverArg]() {
        const QStringList parts = hoverArg.split(QLatin1Char(','));
        if (parts.size() != 2) return;
        bool okX = false;
        bool okY = false;
        const QPointF pt(parts[0].toDouble(&okX), parts[1].toDouble(&okY));
        if (!okX || !okY) return;
        QHoverEvent hoverEv(QEvent::HoverMove, pt, window->mapToGlobal(pt), QPointF(-1, -1), Qt::NoModifier);
        QCoreApplication::sendEvent(window, &hoverEv);
        QMouseEvent moveEv(QEvent::MouseMove, pt, window->mapToGlobal(pt), Qt::NoButton, Qt::NoButton, Qt::NoModifier);
        QCoreApplication::sendEvent(window, &moveEv);
    };

    if (window && !screenshotPath.isEmpty())
    {
        const bool isOffscreen = QGuiApplication::platformName() == QLatin1String("offscreen");
        OffscreenAnimationDriver* driver = nullptr;
        QTimer* pump = nullptr;
        if (isOffscreen)
        {
            driver = new OffscreenAnimationDriver(window);
            driver->install();
            pump = new QTimer(window);
            QObject::connect(pump, &QTimer::timeout, window, [driver]() { driver->step(); });
        }

        // Prime initial frame so layout settles before triggering --focus / --open and waiting for transitions
        QTimer::singleShot(30, window, [window, runActions, sendHover, hoverArg, pump, isOffscreen, screenshotPath]() {
            if (isOffscreen) (void)window->grabWindow();
            runActions();
            if (pump) pump->start(16);
            if (isOffscreen) QTimer::singleShot(30, window, [window]() { (void)window->grabWindow(); });
            if (!hoverArg.isEmpty())
            {
                QTimer::singleShot(260, window, [window, sendHover, isOffscreen]() {
                    sendHover();
                    if (isOffscreen) (void)window->grabWindow();
                });
            }
            const int captureDelay = hoverArg.isEmpty() ? 320 : 620;
            QTimer::singleShot(captureDelay, window, [window, pump, screenshotPath]() {
                if (pump) pump->stop();
                const QImage img = window->grabWindow();
                QCoreApplication::exit(img.save(screenshotPath) ? 0 : 1);
            });
        });
    }
    else if (window && (!focusArg.isEmpty() || !openArg.isEmpty()))
    {
        QTimer::singleShot(120, window, runActions);
    }

    return app.exec();
}
