#include <Natiru/Core/Theme.h>

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QVariant>

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    engine.loadFromModule("NatiruConsumer", "Main");
    if (engine.rootObjects().isEmpty()) return 1;

    auto* button = engine.rootObjects().constFirst();
    if (button->property("text").toString().isEmpty()) return 2;

    natiru::Theme theme;
    theme.SetMode(natiru::Theme::Dark);
    theme.SetTransitionDuration(0);
    theme.setCustomAccent(QColor(0x27, 0x5c, 0xaa, 0x80));
    if (theme.AccentHoverColor().rgba() != 0x8A3869B1u || theme.AccentPressedColor().rgba() != 0x94214D8Fu ||
        theme.AccentTextColor().rgba() != 0xA4638AC2u || theme.AuraColor() != theme.AccentTextColor()) return 3;

    theme.applyPreset(QStringLiteral("compact"));
    if (theme.RadiusCard() != 8 || theme.SpacingMedium() != 7 || theme.FontSizeBase() != 13 || theme.DurationNormal() != 160) return 4;
    theme.resetTheme();
    if (theme.RadiusCard() != 12 || !theme.HasCustomAccent()) return 5;

    for (int size = 0; size < 4; ++size)
    {
        if (!button->setProperty("size", size)) return 6;
        if (button->property("implicitHeight").toInt() != theme.Components().buttonHeight(size)) return 7;
    }
    return 0;
}
