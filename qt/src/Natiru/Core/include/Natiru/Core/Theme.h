#pragma once

#include "ComponentTokens.h"

#include <QColor>
#include <QEasingCurve>
#include <QElapsedTimer>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QtQmlIntegration/qqmlintegration.h>

#include <array>

class QTimer;

namespace natiru
{

class Theme : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    enum Mode
    {
        System = 0,
        Dark = 1,
        Light = 2,
    };
    Q_ENUM(Mode)

    Q_PROPERTY(Mode mode READ GetMode WRITE SetMode NOTIFY modeChanged)
    Q_PROPERTY(bool isDark READ IsDark NOTIFY paletteChanged)
    Q_PROPERTY(QString accent READ Accent WRITE SetAccent NOTIFY accentChanged)
    Q_PROPERTY(QStringList availableAccents READ AvailableAccents CONSTANT)
    Q_PROPERTY(bool hasCustomAccent READ HasCustomAccent NOTIFY accentChanged)
    Q_PROPERTY(QString iconFontFamily READ IconFontFamily WRITE SetIconFontFamily NOTIFY iconFontFamilyChanged)

    Q_PROPERTY(QColor canvasColor READ CanvasColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor surfaceColor READ SurfaceColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor elevatedColor READ ElevatedColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor textColor READ TextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor mutedTextColor READ MutedTextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor placeholderTextColor READ PlaceholderTextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor faintTextColor READ FaintTextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor brightTextColor READ BrightTextColor NOTIFY paletteChanged)

    Q_PROPERTY(QColor accentColor READ AccentColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor accentHoverColor READ AccentHoverColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor accentPressedColor READ AccentPressedColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor accentTextColor READ AccentTextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor accentSoftColor READ AccentSoftColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor accentBorderColor READ AccentBorderColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor auraColor READ AuraColor NOTIFY paletteChanged)

    Q_PROPERTY(QColor warnColor READ WarnColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor successColor READ SuccessColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor dangerColor READ DangerColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor dangerHoverColor READ DangerHoverColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor dangerPressedColor READ DangerPressedColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor infoColor READ InfoColor NOTIFY paletteChanged)

    Q_PROPERTY(QColor fillFaint READ FillFaint NOTIFY paletteChanged)
    Q_PROPERTY(QColor fillHover READ FillHover NOTIFY paletteChanged)
    Q_PROPERTY(QColor fillPressed READ FillPressed NOTIFY paletteChanged)
    Q_PROPERTY(QColor borderColor READ BorderColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor hairline READ Hairline NOTIFY paletteChanged)
    Q_PROPERTY(QColor hairlineStrong READ HairlineStrong NOTIFY paletteChanged)
    Q_PROPERTY(QColor glassTint READ GlassTint NOTIFY paletteChanged)
    Q_PROPERTY(QColor topHighlight READ TopHighlight NOTIFY paletteChanged)
    Q_PROPERTY(QColor shadowColor READ ShadowColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor overlayTint READ OverlayTint NOTIFY paletteChanged)
    Q_PROPERTY(QColor inverseSurfaceColor READ InverseSurfaceColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor inverseTextColor READ InverseTextColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor inverseBorderColor READ InverseBorderColor NOTIFY paletteChanged)
    Q_PROPERTY(QColor scrimColor READ ScrimColor NOTIFY paletteChanged)

    Q_PROPERTY(QString fontFamily READ FontFamily WRITE SetFontFamily RESET ResetFontFamily NOTIFY typographyChanged)
    Q_PROPERTY(QString monoFontFamily READ MonoFontFamily WRITE SetMonoFontFamily RESET ResetMonoFontFamily NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeMicro READ FontSizeMicro WRITE SetFontSizeMicro RESET ResetFontSizeMicro NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeSmall READ FontSizeSmall WRITE SetFontSizeSmall RESET ResetFontSizeSmall NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeMedium READ FontSizeMedium WRITE SetFontSizeMedium RESET ResetFontSizeMedium NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeBase READ FontSizeBase WRITE SetFontSizeBase RESET ResetFontSizeBase NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeTitle READ FontSizeTitle WRITE SetFontSizeTitle RESET ResetFontSizeTitle NOTIFY typographyChanged)
    Q_PROPERTY(int fontSizeHero READ FontSizeHero WRITE SetFontSizeHero RESET ResetFontSizeHero NOTIFY typographyChanged)

    Q_PROPERTY(int radiusSmall READ RadiusSmall WRITE SetRadiusSmall RESET ResetRadiusSmall NOTIFY radiusChanged)
    Q_PROPERTY(int radiusMedium READ RadiusMedium WRITE SetRadiusMedium RESET ResetRadiusMedium NOTIFY radiusChanged)
    Q_PROPERTY(int radiusCard READ RadiusCard WRITE SetRadiusCard RESET ResetRadiusCard NOTIFY radiusChanged)
    Q_PROPERTY(int radiusGlass READ RadiusGlass WRITE SetRadiusGlass RESET ResetRadiusGlass NOTIFY radiusChanged)

    Q_PROPERTY(int spacingXS READ SpacingXS WRITE SetSpacingXS RESET ResetSpacingXS NOTIFY spacingChanged)
    Q_PROPERTY(int spacingSmall READ SpacingSmall WRITE SetSpacingSmall RESET ResetSpacingSmall NOTIFY spacingChanged)
    Q_PROPERTY(int spacingMedium READ SpacingMedium WRITE SetSpacingMedium RESET ResetSpacingMedium NOTIFY spacingChanged)
    Q_PROPERTY(int spacingLarge READ SpacingLarge WRITE SetSpacingLarge RESET ResetSpacingLarge NOTIFY spacingChanged)
    Q_PROPERTY(int spacingXL READ SpacingXL WRITE SetSpacingXL RESET ResetSpacingXL NOTIFY spacingChanged)

    Q_PROPERTY(natiru::ComponentTokens components READ Components NOTIFY paletteChanged)
    Q_PROPERTY(qreal hairlineWidth READ HairlineWidth CONSTANT)
    Q_PROPERTY(qreal disabledOpacity READ DisabledOpacity CONSTANT)
    Q_PROPERTY(int rowHeight READ RowHeight CONSTANT)
    Q_PROPERTY(int titleBarHeight READ TitleBarHeight CONSTANT)
    Q_PROPERTY(int sideBarWidth READ SideBarWidth CONSTANT)

    Q_PROPERTY(int durationFast READ DurationFast WRITE SetDurationFast RESET ResetDurationFast NOTIFY motionChanged)
    Q_PROPERTY(int durationNormal READ DurationNormal WRITE SetDurationNormal RESET ResetDurationNormal NOTIFY motionChanged)
    Q_PROPERTY(int durationSlow READ DurationSlow WRITE SetDurationSlow RESET ResetDurationSlow NOTIFY motionChanged)
    Q_PROPERTY(int durationPress READ DurationPress WRITE SetDurationPress RESET ResetDurationPress NOTIFY motionChanged)
    Q_PROPERTY(int durationPopupIn READ DurationPopupIn WRITE SetDurationPopupIn RESET ResetDurationPopupIn NOTIFY motionChanged)
    Q_PROPERTY(int durationPopupOut READ DurationPopupOut WRITE SetDurationPopupOut RESET ResetDurationPopupOut NOTIFY motionChanged)
    Q_PROPERTY(int transitionDuration READ TransitionDuration WRITE SetTransitionDuration RESET ResetTransitionDuration NOTIFY motionChanged)
    Q_PROPERTY(bool paletteTransitioning READ PaletteTransitioning NOTIFY paletteTransitioningChanged)
    Q_PROPERTY(QString preset READ Preset NOTIFY presetChanged)

public:
    using IconFontLoader = QString (*)();

    explicit Theme(QObject* parent = nullptr);

    // Optional icon packages register a loader during static init so fonts load once QGuiApplication is ready
    static void RegisterIconFontLoader(IconFontLoader loader);

    Mode GetMode() const { return m_mode; }
    void SetMode(Mode mode);
    bool IsDark() const { return m_effectiveDark; }

    QString Accent() const { return m_accent; }
    void SetAccent(const QString& accent);
    QStringList AvailableAccents() const;
    bool HasCustomAccent() const { return m_customAccent.isValid(); }

    QString IconFontFamily() const { return m_iconFontFamily; }
    void SetIconFontFamily(const QString& family);

    QColor CanvasColor() const;
    QColor SurfaceColor() const;
    QColor ElevatedColor() const;
    QColor TextColor() const;
    QColor MutedTextColor() const;
    QColor PlaceholderTextColor() const;
    QColor FaintTextColor() const;
    QColor BrightTextColor() const;

    QColor AccentColor() const;
    QColor AccentHoverColor() const;
    QColor AccentPressedColor() const;
    QColor AccentTextColor() const;
    QColor AccentSoftColor() const;
    QColor AccentBorderColor() const;
    QColor AuraColor() const;

    QColor WarnColor() const;
    QColor SuccessColor() const;
    QColor DangerColor() const;
    QColor DangerHoverColor() const;
    QColor DangerPressedColor() const;
    QColor InfoColor() const;

    QColor FillFaint() const;
    QColor FillHover() const;
    QColor FillPressed() const;
    QColor BorderColor() const;
    QColor Hairline() const;
    QColor HairlineStrong() const;
    QColor GlassTint() const;
    QColor TopHighlight() const;
    QColor ShadowColor() const;
    QColor OverlayTint() const;
    QColor InverseSurfaceColor() const;
    QColor InverseTextColor() const;
    QColor InverseBorderColor() const;
    QColor ScrimColor() const;

    // Runtime overrides fall back to the generated token table while unset
    QString FontFamily() const;
    void SetFontFamily(const QString& family);
    void ResetFontFamily();
    QString MonoFontFamily() const;
    void SetMonoFontFamily(const QString& family);
    void ResetMonoFontFamily();
    int FontSizeMicro() const;
    void SetFontSizeMicro(int value);
    void ResetFontSizeMicro();
    int FontSizeSmall() const;
    void SetFontSizeSmall(int value);
    void ResetFontSizeSmall();
    int FontSizeMedium() const;
    void SetFontSizeMedium(int value);
    void ResetFontSizeMedium();
    int FontSizeBase() const;
    void SetFontSizeBase(int value);
    void ResetFontSizeBase();
    int FontSizeTitle() const;
    void SetFontSizeTitle(int value);
    void ResetFontSizeTitle();
    int FontSizeHero() const;
    void SetFontSizeHero(int value);
    void ResetFontSizeHero();

    int RadiusSmall() const;
    void SetRadiusSmall(int value);
    void ResetRadiusSmall();
    int RadiusMedium() const;
    void SetRadiusMedium(int value);
    void ResetRadiusMedium();
    int RadiusCard() const;
    void SetRadiusCard(int value);
    void ResetRadiusCard();
    int RadiusGlass() const;
    void SetRadiusGlass(int value);
    void ResetRadiusGlass();

    int SpacingXS() const;
    void SetSpacingXS(int value);
    void ResetSpacingXS();
    int SpacingSmall() const;
    void SetSpacingSmall(int value);
    void ResetSpacingSmall();
    int SpacingMedium() const;
    void SetSpacingMedium(int value);
    void ResetSpacingMedium();
    int SpacingLarge() const;
    void SetSpacingLarge(int value);
    void ResetSpacingLarge();
    int SpacingXL() const;
    void SetSpacingXL(int value);
    void ResetSpacingXL();

    ComponentTokens Components() const { return ComponentTokens(m_effectiveDark); }
    qreal HairlineWidth() const;
    qreal DisabledOpacity() const;
    int RowHeight() const;
    int TitleBarHeight() const;
    int SideBarWidth() const;

    int DurationFast() const;
    void SetDurationFast(int value);
    void ResetDurationFast();
    int DurationNormal() const;
    void SetDurationNormal(int value);
    void ResetDurationNormal();
    int DurationSlow() const;
    void SetDurationSlow(int value);
    void ResetDurationSlow();
    int DurationPress() const;
    void SetDurationPress(int value);
    void ResetDurationPress();
    int DurationPopupIn() const;
    void SetDurationPopupIn(int value);
    void ResetDurationPopupIn();
    int DurationPopupOut() const;
    void SetDurationPopupOut(int value);
    void ResetDurationPopupOut();
    int TransitionDuration() const;
    void SetTransitionDuration(int value);
    void ResetTransitionDuration();
    bool PaletteTransitioning() const { return m_paletteTransitioning; }

    QString Preset() const { return m_preset; }

    Q_INVOKABLE void toggleMode();
    Q_INVOKABLE void setCustomAccent(const QColor& primary, const QColor& aura = QColor());
    Q_INVOKABLE void clearCustomAccent();
    Q_INVOKABLE void applyPreset(const QString& preset);
    Q_INVOKABLE void resetTheme();
    Q_INVOKABLE QStringList availablePresets() const;
    Q_INVOKABLE QColor withAlpha(const QColor& color, qreal alpha) const;
    Q_INVOKABLE QColor mix(const QColor& from, const QColor& to, qreal t) const;

Q_SIGNALS:
    void modeChanged();
    void accentChanged();
    void iconFontFamilyChanged();
    void paletteChanged();
    void paletteTransitioningChanged();
    void typographyChanged();
    void radiusChanged();
    void spacingChanged();
    void motionChanged();
    void presetChanged();

private:
    enum ColorSlot
    {
        Canvas = 0,
        Surface,
        Elevated,
        Text,
        MutedText,
        PlaceholderText,
        FaintText,
        BrightText,
        AccentSlot,
        AccentHover,
        AccentPressed,
        AccentText,
        AccentSoft,
        AccentBorder,
        Aura,
        Warn,
        Success,
        Danger,
        DangerHover,
        DangerPressed,
        Info,
        FillFaintSlot,
        FillHoverSlot,
        FillPressedSlot,
        Border,
        HairlineSlot,
        HairlineStrongSlot,
        GlassTintSlot,
        TopHighlightSlot,
        Shadow,
        OverlayTintSlot,
        InverseSurface,
        InverseText,
        InverseBorder,
        Scrim,
        ColorSlotCount,
    };
    using ColorArray = std::array<QColor, ColorSlotCount>;

    bool ResolveEffectiveDark() const;
    void UpdateEffectiveDark();
    ColorArray BuildTargetColors() const;
    void BeginPaletteTransition(bool animate);
    void SetPaletteTransitioning(bool transitioning);

    Mode m_mode = Dark;
    bool m_effectiveDark = true;
    QString m_accent;
    QColor m_customAccent;
    QColor m_customAura;
    QString m_iconFontFamily;
    QString m_preset = QStringLiteral("default");
    bool m_paletteTransitioning = false;
    int m_activeTransitionDuration = 0;
    ColorArray m_fromColors;
    ColorArray m_toColors;
    ColorArray m_currentColors;
    QElapsedTimer m_transitionElapsed;
    QEasingCurve m_transitionEasing{QEasingCurve::OutCubic};
    QTimer* m_transitionTimer = nullptr;

    // Runtime overrides: an unset value (<= 0 for ints, empty for strings) falls back to the token table
    QString m_fontFamily;
    QString m_monoFontFamily;
    // -1 marks "not overridden": 0 is a valid override (e.g. square corners or instant, non-animated transitions)
    int m_fontSizeMicro = -1;
    int m_fontSizeSmall = -1;
    int m_fontSizeMedium = -1;
    int m_fontSizeBase = -1;
    int m_fontSizeTitle = -1;
    int m_fontSizeHero = -1;
    int m_radiusSmall = -1;
    int m_radiusMedium = -1;
    int m_radiusCard = -1;
    int m_radiusGlass = -1;
    int m_spacingXS = -1;
    int m_spacingSmall = -1;
    int m_spacingMedium = -1;
    int m_spacingLarge = -1;
    int m_spacingXL = -1;
    int m_durationFast = -1;
    int m_durationNormal = -1;
    int m_durationSlow = -1;
    int m_durationPress = -1;
    int m_durationPopupIn = -1;
    int m_durationPopupOut = -1;
    int m_transitionDuration = -1;
};

} // namespace natiru
