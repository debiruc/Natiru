#include "Natiru/Core/Theme.h"

#include "GeneratedTokens.h"

#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QScreen>
#include <QStyleHints>

#include <algorithm>
#include <mutex>

namespace natiru
{

namespace
{

Theme::IconFontLoader g_iconFontLoader = nullptr;

QColor FromArgb(std::uint32_t argb)
{ return QColor::fromRgba(static_cast<QRgb>(argb)); }

QString FromView(std::string_view view)
{ return QString::fromUtf8(view.data(), static_cast<qsizetype>(view.size())); }

QColor WithAlphaRgb(const QColor& color, qreal alpha)
{
    QColor out = color;
    out.setAlphaF(static_cast<float>(std::clamp(alpha, 0.0, 1.0)));
    return out;
}

QColor MixRgb(const QColor& from, const QColor& to, qreal t)
{
    const qreal k = std::clamp(t, 0.0, 1.0);
    const qreal inv = 1.0 - k;
    return QColor::fromRgbF(
        static_cast<float>(from.redF() * inv + to.redF() * k),
        static_cast<float>(from.greenF() * inv + to.greenF() * k),
        static_cast<float>(from.blueF() * inv + to.blueF() * k),
        static_cast<float>(from.alphaF() * inv + to.alphaF() * k));
}

const tokens::PaletteRgba& ActivePalette(bool dark, const QString& accent)
{
    const QByteArray utf8 = accent.toUtf8();
    return tokens::PaletteFor(dark, std::string_view(utf8.constData(), static_cast<std::size_t>(utf8.size())));
}

QString NormalizeAccent(const QString& accent)
{
    const QByteArray utf8 = accent.toUtf8();
    const std::string_view view(utf8.constData(), static_cast<std::size_t>(utf8.size()));
    for (const auto& entry : tokens::kDarkAccents)
    {
        if (entry.id == view) return FromView(entry.id);
    }
    return FromView(tokens::kDefaultAccent);
}

QString EnsureFontsLoaded()
{
    static std::once_flag once;
    static QString defaultIconFamily;
    std::call_once(once, []() {
#ifdef NATIRU_EMBED_FONTS
        QFontDatabase::addApplicationFont(QStringLiteral(":/natiru/fonts/Inter-Regular.ttf"));
        QFontDatabase::addApplicationFont(QStringLiteral(":/natiru/fonts/Inter-Medium.ttf"));
        QFontDatabase::addApplicationFont(QStringLiteral(":/natiru/fonts/JetBrainsMono-Regular.ttf"));
#endif
        const QString primary = FromView(tokens::kFontFamily);
        const QString mono = FromView(tokens::kMonoFontFamily);
#if defined(Q_OS_WIN)
        const QStringList cjk = {QStringLiteral("Microsoft YaHei UI"), QStringLiteral("Segoe UI")};
#elif defined(Q_OS_MACOS)
        const QStringList cjk = {QStringLiteral("PingFang SC"), QStringLiteral("Hiragino Sans GB")};
#else
        const QStringList cjk = {QStringLiteral("Noto Sans CJK SC"), QStringLiteral("Noto Sans")};
#endif
        QFont::insertSubstitutions(primary, cjk);
        QFont::insertSubstitutions(mono, cjk);

        if (g_iconFontLoader) defaultIconFamily = g_iconFontLoader();
    });
    return defaultIconFamily;
}

} // namespace

void Theme::RegisterIconFontLoader(IconFontLoader loader)
{ g_iconFontLoader = loader; }

Theme::Theme(QObject* parent) : QObject(parent), m_accent(FromView(tokens::kDefaultAccent)), m_iconFontFamily(EnsureFontsLoaded())
{
    m_effectiveDark = ResolveEffectiveDark();
    if (QStyleHints* hints = QGuiApplication::styleHints())
    {
        connect(hints, &QStyleHints::colorSchemeChanged, this, [this](Qt::ColorScheme) {
            if (m_mode == System) UpdateEffectiveDark();
        });
    }
}

bool Theme::ResolveEffectiveDark() const
{
    if (m_mode == Dark) return true;
    if (m_mode == Light) return false;
    const QStyleHints* hints = QGuiApplication::styleHints();
    if (!hints) return true;
    return hints->colorScheme() != Qt::ColorScheme::Light;
}

void Theme::UpdateEffectiveDark()
{
    const bool next = ResolveEffectiveDark();
    if (m_effectiveDark == next) return;
    m_effectiveDark = next;
    Q_EMIT paletteChanged();
}

void Theme::SetMode(Mode mode)
{
    if (m_mode == mode) return;
    m_mode = mode;
    Q_EMIT modeChanged();
    UpdateEffectiveDark();
}

void Theme::SetAccent(const QString& accent)
{
    const QString normalized = NormalizeAccent(accent);
    const bool hadCustom = m_customAccent.isValid();
    if (m_accent == normalized && !hadCustom) return;
    m_accent = normalized;
    m_customAccent = QColor();
    m_customAura = QColor();
    Q_EMIT accentChanged();
    Q_EMIT paletteChanged();
}

QStringList Theme::AvailableAccents() const
{
    QStringList ids;
    ids.reserve(static_cast<qsizetype>(tokens::kDarkAccents.size()));
    for (const auto& entry : tokens::kDarkAccents) ids.append(FromView(entry.id));
    return ids;
}

void Theme::SetIconFontFamily(const QString& family)
{
    if (m_iconFontFamily == family) return;
    m_iconFontFamily = family;
    Q_EMIT iconFontFamilyChanged();
}

void Theme::toggleMode()
{ SetMode(m_effectiveDark ? Light : Dark); }

void Theme::setCustomAccent(const QColor& primary, const QColor& aura)
{
    if (!primary.isValid()) return;
    m_customAccent = primary;
    m_customAura = aura.isValid() ? aura : MixRgb(primary, QColor(255, 255, 255), 0.28);
    Q_EMIT accentChanged();
    Q_EMIT paletteChanged();
}

void Theme::clearCustomAccent()
{
    if (!m_customAccent.isValid()) return;
    m_customAccent = QColor();
    m_customAura = QColor();
    Q_EMIT accentChanged();
    Q_EMIT paletteChanged();
}

QColor Theme::CanvasColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).canvas); }
QColor Theme::SurfaceColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).surface); }
QColor Theme::ElevatedColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).elevated); }
QColor Theme::TextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).text); }
QColor Theme::MutedTextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).mutedText); }
QColor Theme::PlaceholderTextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).placeholderText); }
QColor Theme::FaintTextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).faintText); }
QColor Theme::BrightTextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).brightText); }

QColor Theme::AccentColor() const
{ return m_customAccent.isValid() ? m_customAccent : FromArgb(ActivePalette(m_effectiveDark, m_accent).accent); }

QColor Theme::AccentHoverColor() const
{
    if (m_customAccent.isValid()) return MixRgb(m_customAccent, m_effectiveDark ? QColor(255, 255, 255) : QColor(0, 0, 0), 0.08);
    return FromArgb(ActivePalette(m_effectiveDark, m_accent).accentHover);
}

QColor Theme::AccentPressedColor() const
{
    if (m_customAccent.isValid()) return MixRgb(m_customAccent, QColor(0, 0, 0), 0.16);
    return FromArgb(ActivePalette(m_effectiveDark, m_accent).accentPressed);
}

QColor Theme::AccentTextColor() const
{
    if (m_customAccent.isValid())
        return m_effectiveDark ? MixRgb(m_customAccent, QColor(255, 255, 255), 0.28) : MixRgb(m_customAccent, QColor(0, 0, 0), 0.16);
    return FromArgb(ActivePalette(m_effectiveDark, m_accent).accentText);
}

QColor Theme::AccentSoftColor() const
{
    if (m_customAccent.isValid()) return WithAlphaRgb(m_customAccent, m_effectiveDark ? 0.14 : 0.12);
    return FromArgb(ActivePalette(m_effectiveDark, m_accent).accentSoft);
}

QColor Theme::AccentBorderColor() const
{
    if (m_customAccent.isValid()) return WithAlphaRgb(m_customAccent, m_effectiveDark ? 0.42 : 0.36);
    return FromArgb(ActivePalette(m_effectiveDark, m_accent).accentBorder);
}

QColor Theme::AuraColor() const
{ return m_customAura.isValid() ? m_customAura : FromArgb(ActivePalette(m_effectiveDark, m_accent).aura); }

QColor Theme::WarnColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).warn); }
QColor Theme::SuccessColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).success); }
QColor Theme::DangerColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).danger); }
QColor Theme::DangerHoverColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).dangerHover); }
QColor Theme::DangerPressedColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).dangerPressed); }
QColor Theme::InfoColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).info); }

QColor Theme::FillFaint() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).fillFaint); }
QColor Theme::FillHover() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).fillHover); }
QColor Theme::FillPressed() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).fillPressed); }
QColor Theme::BorderColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).border); }
QColor Theme::Hairline() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).hairline); }
QColor Theme::HairlineStrong() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).hairlineStrong); }
QColor Theme::GlassTint() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).glassTint); }
QColor Theme::TopHighlight() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).topHighlight); }
QColor Theme::ShadowColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).shadow); }
QColor Theme::OverlayTint() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).overlayTint); }
QColor Theme::InverseSurfaceColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).inverseSurface); }
QColor Theme::InverseTextColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).inverseText); }
QColor Theme::InverseBorderColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).inverseBorder); }
QColor Theme::ScrimColor() const { return FromArgb(ActivePalette(m_effectiveDark, m_accent).scrim); }

QString Theme::FontFamily() const { return m_fontFamily.isEmpty() ? FromView(tokens::kFontFamily) : m_fontFamily; }
void Theme::SetFontFamily(const QString& family)
{
    if (FontFamily() == family) return;
    m_fontFamily = family == FromView(tokens::kFontFamily) ? QString() : family;
    Q_EMIT typographyChanged();
}
void Theme::ResetFontFamily() { SetFontFamily(FromView(tokens::kFontFamily)); }

QString Theme::MonoFontFamily() const { return m_monoFontFamily.isEmpty() ? FromView(tokens::kMonoFontFamily) : m_monoFontFamily; }
void Theme::SetMonoFontFamily(const QString& family)
{
    if (MonoFontFamily() == family) return;
    m_monoFontFamily = family == FromView(tokens::kMonoFontFamily) ? QString() : family;
    Q_EMIT typographyChanged();
}
void Theme::ResetMonoFontFamily() { SetMonoFontFamily(FromView(tokens::kMonoFontFamily)); }

namespace
{

template <typename Notify>
void ApplyInt(int current, int next, int& storage, int token, Notify notify)
{
    if (current == next) return;
    storage = next == token ? -1 : next;
    notify();
}

} // namespace

int Theme::FontSizeMicro() const { return m_fontSizeMicro >= 0 ? m_fontSizeMicro : tokens::kFontSizeMicro; }
void Theme::SetFontSizeMicro(int value)
{ ApplyInt(FontSizeMicro(), value, m_fontSizeMicro, tokens::kFontSizeMicro, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeMicro() { SetFontSizeMicro(tokens::kFontSizeMicro); }

int Theme::FontSizeSmall() const { return m_fontSizeSmall >= 0 ? m_fontSizeSmall : tokens::kFontSizeSmall; }
void Theme::SetFontSizeSmall(int value)
{ ApplyInt(FontSizeSmall(), value, m_fontSizeSmall, tokens::kFontSizeSmall, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeSmall() { SetFontSizeSmall(tokens::kFontSizeSmall); }

int Theme::FontSizeMedium() const { return m_fontSizeMedium >= 0 ? m_fontSizeMedium : tokens::kFontSizeMedium; }
void Theme::SetFontSizeMedium(int value)
{ ApplyInt(FontSizeMedium(), value, m_fontSizeMedium, tokens::kFontSizeMedium, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeMedium() { SetFontSizeMedium(tokens::kFontSizeMedium); }

int Theme::FontSizeBase() const { return m_fontSizeBase >= 0 ? m_fontSizeBase : tokens::kFontSizeBase; }
void Theme::SetFontSizeBase(int value)
{ ApplyInt(FontSizeBase(), value, m_fontSizeBase, tokens::kFontSizeBase, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeBase() { SetFontSizeBase(tokens::kFontSizeBase); }

int Theme::FontSizeTitle() const { return m_fontSizeTitle >= 0 ? m_fontSizeTitle : tokens::kFontSizeTitle; }
void Theme::SetFontSizeTitle(int value)
{ ApplyInt(FontSizeTitle(), value, m_fontSizeTitle, tokens::kFontSizeTitle, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeTitle() { SetFontSizeTitle(tokens::kFontSizeTitle); }

int Theme::FontSizeHero() const { return m_fontSizeHero >= 0 ? m_fontSizeHero : tokens::kFontSizeHero; }
void Theme::SetFontSizeHero(int value)
{ ApplyInt(FontSizeHero(), value, m_fontSizeHero, tokens::kFontSizeHero, [this]() { Q_EMIT typographyChanged(); }); }
void Theme::ResetFontSizeHero() { SetFontSizeHero(tokens::kFontSizeHero); }

int Theme::RadiusSmall() const { return m_radiusSmall >= 0 ? m_radiusSmall : tokens::kRadiusSmall; }
void Theme::SetRadiusSmall(int value)
{ ApplyInt(RadiusSmall(), value, m_radiusSmall, tokens::kRadiusSmall, [this]() { Q_EMIT radiusChanged(); }); }
void Theme::ResetRadiusSmall() { SetRadiusSmall(tokens::kRadiusSmall); }

int Theme::RadiusMedium() const { return m_radiusMedium >= 0 ? m_radiusMedium : tokens::kRadiusMedium; }
void Theme::SetRadiusMedium(int value)
{ ApplyInt(RadiusMedium(), value, m_radiusMedium, tokens::kRadiusMedium, [this]() { Q_EMIT radiusChanged(); }); }
void Theme::ResetRadiusMedium() { SetRadiusMedium(tokens::kRadiusMedium); }

int Theme::RadiusCard() const { return m_radiusCard >= 0 ? m_radiusCard : tokens::kRadiusCard; }
void Theme::SetRadiusCard(int value)
{ ApplyInt(RadiusCard(), value, m_radiusCard, tokens::kRadiusCard, [this]() { Q_EMIT radiusChanged(); }); }
void Theme::ResetRadiusCard() { SetRadiusCard(tokens::kRadiusCard); }

int Theme::RadiusGlass() const { return m_radiusGlass >= 0 ? m_radiusGlass : tokens::kRadiusGlass; }
void Theme::SetRadiusGlass(int value)
{ ApplyInt(RadiusGlass(), value, m_radiusGlass, tokens::kRadiusGlass, [this]() { Q_EMIT radiusChanged(); }); }
void Theme::ResetRadiusGlass() { SetRadiusGlass(tokens::kRadiusGlass); }

int Theme::SpacingXS() const { return m_spacingXS >= 0 ? m_spacingXS : tokens::kSpacingXS; }
void Theme::SetSpacingXS(int value)
{ ApplyInt(SpacingXS(), value, m_spacingXS, tokens::kSpacingXS, [this]() { Q_EMIT spacingChanged(); }); }
void Theme::ResetSpacingXS() { SetSpacingXS(tokens::kSpacingXS); }

int Theme::SpacingSmall() const { return m_spacingSmall >= 0 ? m_spacingSmall : tokens::kSpacingSmall; }
void Theme::SetSpacingSmall(int value)
{ ApplyInt(SpacingSmall(), value, m_spacingSmall, tokens::kSpacingSmall, [this]() { Q_EMIT spacingChanged(); }); }
void Theme::ResetSpacingSmall() { SetSpacingSmall(tokens::kSpacingSmall); }

int Theme::SpacingMedium() const { return m_spacingMedium >= 0 ? m_spacingMedium : tokens::kSpacingMedium; }
void Theme::SetSpacingMedium(int value)
{ ApplyInt(SpacingMedium(), value, m_spacingMedium, tokens::kSpacingMedium, [this]() { Q_EMIT spacingChanged(); }); }
void Theme::ResetSpacingMedium() { SetSpacingMedium(tokens::kSpacingMedium); }

int Theme::SpacingLarge() const { return m_spacingLarge >= 0 ? m_spacingLarge : tokens::kSpacingLarge; }
void Theme::SetSpacingLarge(int value)
{ ApplyInt(SpacingLarge(), value, m_spacingLarge, tokens::kSpacingLarge, [this]() { Q_EMIT spacingChanged(); }); }
void Theme::ResetSpacingLarge() { SetSpacingLarge(tokens::kSpacingLarge); }

int Theme::SpacingXL() const { return m_spacingXL >= 0 ? m_spacingXL : tokens::kSpacingXL; }
void Theme::SetSpacingXL(int value)
{ ApplyInt(SpacingXL(), value, m_spacingXL, tokens::kSpacingXL, [this]() { Q_EMIT spacingChanged(); }); }
void Theme::ResetSpacingXL() { SetSpacingXL(tokens::kSpacingXL); }

qreal Theme::HairlineWidth() const
{
    const QScreen* screen = QGuiApplication::primaryScreen();
    const qreal dpr = screen ? std::max<qreal>(1.0, screen->devicePixelRatio()) : 1.0;
    return 1.0 / dpr;
}

qreal Theme::DisabledOpacity() const { return tokens::kDisabledOpacity; }
int Theme::RowHeight() const { return tokens::kRowHeight; }
int Theme::TitleBarHeight() const { return tokens::kTitleBarHeight; }
int Theme::SideBarWidth() const { return tokens::kSideBarWidth; }

int Theme::DurationFast() const { return m_durationFast >= 0 ? m_durationFast : tokens::kDurationFast; }
void Theme::SetDurationFast(int value)
{ ApplyInt(DurationFast(), value, m_durationFast, tokens::kDurationFast, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationFast() { SetDurationFast(tokens::kDurationFast); }

int Theme::DurationNormal() const { return m_durationNormal >= 0 ? m_durationNormal : tokens::kDurationNormal; }
void Theme::SetDurationNormal(int value)
{ ApplyInt(DurationNormal(), value, m_durationNormal, tokens::kDurationNormal, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationNormal() { SetDurationNormal(tokens::kDurationNormal); }

int Theme::DurationSlow() const { return m_durationSlow >= 0 ? m_durationSlow : tokens::kDurationSlow; }
void Theme::SetDurationSlow(int value)
{ ApplyInt(DurationSlow(), value, m_durationSlow, tokens::kDurationSlow, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationSlow() { SetDurationSlow(tokens::kDurationSlow); }

int Theme::DurationPress() const { return m_durationPress >= 0 ? m_durationPress : tokens::kDurationPress; }
void Theme::SetDurationPress(int value)
{ ApplyInt(DurationPress(), value, m_durationPress, tokens::kDurationPress, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationPress() { SetDurationPress(tokens::kDurationPress); }

int Theme::DurationPopupIn() const { return m_durationPopupIn >= 0 ? m_durationPopupIn : tokens::kDurationPopupIn; }
void Theme::SetDurationPopupIn(int value)
{ ApplyInt(DurationPopupIn(), value, m_durationPopupIn, tokens::kDurationPopupIn, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationPopupIn() { SetDurationPopupIn(tokens::kDurationPopupIn); }

int Theme::DurationPopupOut() const { return m_durationPopupOut >= 0 ? m_durationPopupOut : tokens::kDurationPopupOut; }
void Theme::SetDurationPopupOut(int value)
{ ApplyInt(DurationPopupOut(), value, m_durationPopupOut, tokens::kDurationPopupOut, [this]() { Q_EMIT motionChanged(); }); }
void Theme::ResetDurationPopupOut() { SetDurationPopupOut(tokens::kDurationPopupOut); }

void Theme::ClearOverrides()
{
    m_fontFamily.clear();
    m_monoFontFamily.clear();
    m_fontSizeMicro = m_fontSizeSmall = m_fontSizeMedium = m_fontSizeBase = m_fontSizeTitle = m_fontSizeHero = -1;
    m_radiusSmall = m_radiusMedium = m_radiusCard = m_radiusGlass = -1;
    m_spacingXS = m_spacingSmall = m_spacingMedium = m_spacingLarge = m_spacingXL = -1;
    m_durationFast = m_durationNormal = m_durationSlow = -1;
    m_durationPress = m_durationPopupIn = m_durationPopupOut = -1;
}

QStringList Theme::availablePresets() const
{ return {QStringLiteral("default"), QStringLiteral("sharp"), QStringLiteral("rounded"), QStringLiteral("compact")}; }

void Theme::applyPreset(const QString& preset)
{
    const QString id = preset.toLower();
    if (!availablePresets().contains(id)) return;

    ClearOverrides();
    if (id == QLatin1String("sharp")) {
        m_radiusSmall = 2; m_radiusMedium = 3; m_radiusCard = 4; m_radiusGlass = 5;
    } else if (id == QLatin1String("rounded")) {
        m_radiusSmall = 10; m_radiusMedium = 12; m_radiusCard = 18; m_radiusGlass = 20;
    } else if (id == QLatin1String("compact")) {
        m_radiusSmall = 5; m_radiusMedium = 6; m_radiusCard = 8; m_radiusGlass = 10;
        m_spacingXS = 3; m_spacingSmall = 4; m_spacingMedium = 7; m_spacingLarge = 11; m_spacingXL = 16;
        m_fontSizeMicro = 10; m_fontSizeSmall = 11; m_fontSizeMedium = 12; m_fontSizeBase = 13;
        m_fontSizeTitle = 15; m_fontSizeHero = 22;
        m_durationFast = 110; m_durationNormal = 160; m_durationSlow = 210;
        m_durationPress = 90; m_durationPopupIn = 120; m_durationPopupOut = 90;
    }

    if (m_preset != id) {
        m_preset = id;
        Q_EMIT presetChanged();
    }
    Q_EMIT typographyChanged();
    Q_EMIT radiusChanged();
    Q_EMIT spacingChanged();
    Q_EMIT motionChanged();
}

void Theme::resetTheme()
{
    applyPreset(QStringLiteral("default"));
}

QColor Theme::withAlpha(const QColor& color, qreal alpha) const
{ return WithAlphaRgb(color, alpha); }

QColor Theme::mix(const QColor& from, const QColor& to, qreal t) const
{ return MixRgb(from, to, t); }

} // namespace natiru
