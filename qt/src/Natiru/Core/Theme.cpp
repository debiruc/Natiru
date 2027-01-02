#include "Natiru/Core/Theme.h"

#include "GeneratedTokens.h"

#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QScreen>
#include <QStyleHints>
#include <QTimer>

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

QColor MapAccent(const QColor& color, const std::array<std::uint8_t, 256>& channels)
{
    // Both black and white mix targets are opaque
    const int alpha = channels[255] == 255 ? channels[color.alpha()] : 255 - channels[255 - color.alpha()];
    return QColor(channels[color.red()], channels[color.green()], channels[color.blue()], alpha);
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
    m_fromColors = BuildTargetColors();
    m_toColors = m_fromColors;
    m_currentColors = m_fromColors;

    m_transitionTimer = new QTimer(this);
    m_transitionTimer->setTimerType(Qt::PreciseTimer);
    m_transitionTimer->setInterval(16);
    connect(m_transitionTimer, &QTimer::timeout, this, [this]() {
        const qint64 elapsed = m_transitionElapsed.elapsed();
        const int duration = std::max(1, m_activeTransitionDuration);
        if (elapsed >= duration)
        {
            m_transitionTimer->stop();
            m_currentColors = m_toColors;
            Q_EMIT paletteChanged();
            SetPaletteTransitioning(false);
            return;
        }
        const qreal t = m_transitionEasing.valueForProgress(static_cast<qreal>(elapsed) / duration);
        for (std::size_t i = 0; i < ColorSlotCount; ++i)
            m_currentColors[i] = MixRgb(m_fromColors[i], m_toColors[i], t);
        Q_EMIT paletteChanged();
    });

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

Theme::ColorArray Theme::BuildTargetColors() const
{
    const tokens::PaletteRgba& p = ActivePalette(m_effectiveDark, m_accent);
    const bool hasCustom = m_customAccent.isValid();
    ColorArray out;
    out[Canvas] = FromArgb(p.canvas);
    out[Surface] = FromArgb(p.surface);
    out[Elevated] = FromArgb(p.elevated);
    out[Text] = FromArgb(p.text);
    out[MutedText] = FromArgb(p.mutedText);
    out[PlaceholderText] = FromArgb(p.placeholderText);
    out[FaintText] = FromArgb(p.faintText);
    out[BrightText] = FromArgb(p.brightText);
    out[AccentSlot] = FromArgb(p.accent);
    out[AccentHover] = FromArgb(p.accentHover);
    out[AccentPressed] = FromArgb(p.accentPressed);
    out[AccentText] = FromArgb(p.accentText);
    out[AccentSoft] = FromArgb(p.accentSoft);
    out[AccentBorder] = FromArgb(p.accentBorder);
    if (hasCustom)
    {
        out[AccentSlot] = m_customAccent;
        out[AccentHover] = MapAccent(m_customAccent, m_effectiveDark ? tokens::kHoverDark : tokens::kHoverLight);
        out[AccentPressed] = MapAccent(m_customAccent, tokens::kPressed);
        out[AccentText] = m_effectiveDark ? MapAccent(m_customAccent, tokens::kLift) : out[AccentPressed];
        out[AccentSoft] = out[AccentBorder] = m_customAccent;
        out[AccentSoft].setAlpha(m_effectiveDark ? tokens::kSoftAlphaDark : tokens::kSoftAlphaLight);
        out[AccentBorder].setAlpha(m_effectiveDark ? tokens::kBorderAlphaDark : tokens::kBorderAlphaLight);
    }
    out[Aura] = m_customAura.isValid() ? m_customAura : FromArgb(p.aura);
    out[Warn] = FromArgb(p.warn);
    out[Success] = FromArgb(p.success);
    out[Danger] = FromArgb(p.danger);
    out[DangerHover] = FromArgb(p.dangerHover);
    out[DangerPressed] = FromArgb(p.dangerPressed);
    out[Info] = FromArgb(p.info);
    out[FillFaintSlot] = FromArgb(p.fillFaint);
    out[FillHoverSlot] = FromArgb(p.fillHover);
    out[FillPressedSlot] = FromArgb(p.fillPressed);
    out[Border] = FromArgb(p.border);
    out[HairlineSlot] = FromArgb(p.hairline);
    out[HairlineStrongSlot] = FromArgb(p.hairlineStrong);
    out[GlassTintSlot] = FromArgb(p.glassTint);
    out[TopHighlightSlot] = FromArgb(p.topHighlight);
    out[Shadow] = FromArgb(p.shadow);
    out[OverlayTintSlot] = FromArgb(p.overlayTint);
    out[InverseSurface] = FromArgb(p.inverseSurface);
    out[InverseText] = FromArgb(p.inverseText);
    out[InverseBorder] = FromArgb(p.inverseBorder);
    out[Scrim] = FromArgb(p.scrim);
    return out;
}

void Theme::SetPaletteTransitioning(bool transitioning)
{
    if (m_paletteTransitioning == transitioning) return;
    m_paletteTransitioning = transitioning;
    Q_EMIT paletteTransitioningChanged();
}

void Theme::BeginPaletteTransition(bool animate)
{
    const ColorArray target = BuildTargetColors();
    if (target == m_currentColors && !m_paletteTransitioning)
    {
        Q_EMIT paletteChanged();
        return;
    }

    const int duration = TransitionDuration();
    // Skip animation before any window is created so CLI startup flags settle on frame 0
    if (!animate || duration <= 0 || QGuiApplication::allWindows().isEmpty())
    {
        if (m_transitionTimer) m_transitionTimer->stop();
        m_fromColors = target;
        m_toColors = target;
        m_currentColors = target;
        SetPaletteTransitioning(false);
        Q_EMIT paletteChanged();
        return;
    }

    m_fromColors = m_currentColors;
    m_toColors = target;
    m_activeTransitionDuration = duration;
    SetPaletteTransitioning(true);
    m_transitionElapsed.start();
    m_transitionTimer->start();
    Q_EMIT paletteChanged();
}

void Theme::UpdateEffectiveDark()
{
    const bool next = ResolveEffectiveDark();
    if (m_effectiveDark == next) return;
    m_effectiveDark = next;
    BeginPaletteTransition(true);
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
    BeginPaletteTransition(true);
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
    m_customAura = aura.isValid() ? aura : MapAccent(primary, tokens::kLift);
    Q_EMIT accentChanged();
    BeginPaletteTransition(true);
}

void Theme::clearCustomAccent()
{
    if (!m_customAccent.isValid()) return;
    m_customAccent = QColor();
    m_customAura = QColor();
    Q_EMIT accentChanged();
    BeginPaletteTransition(true);
}

QColor Theme::CanvasColor() const { return m_currentColors[Canvas]; }
QColor Theme::SurfaceColor() const { return m_currentColors[Surface]; }
QColor Theme::ElevatedColor() const { return m_currentColors[Elevated]; }
QColor Theme::TextColor() const { return m_currentColors[Text]; }
QColor Theme::MutedTextColor() const { return m_currentColors[MutedText]; }
QColor Theme::PlaceholderTextColor() const { return m_currentColors[PlaceholderText]; }
QColor Theme::FaintTextColor() const { return m_currentColors[FaintText]; }
QColor Theme::BrightTextColor() const { return m_currentColors[BrightText]; }
QColor Theme::AccentColor() const { return m_currentColors[AccentSlot]; }
QColor Theme::AccentHoverColor() const { return m_currentColors[AccentHover]; }
QColor Theme::AccentPressedColor() const { return m_currentColors[AccentPressed]; }
QColor Theme::AccentTextColor() const { return m_currentColors[AccentText]; }
QColor Theme::AccentSoftColor() const { return m_currentColors[AccentSoft]; }
QColor Theme::AccentBorderColor() const { return m_currentColors[AccentBorder]; }
QColor Theme::AuraColor() const { return m_currentColors[Aura]; }
QColor Theme::WarnColor() const { return m_currentColors[Warn]; }
QColor Theme::SuccessColor() const { return m_currentColors[Success]; }
QColor Theme::DangerColor() const { return m_currentColors[Danger]; }
QColor Theme::DangerHoverColor() const { return m_currentColors[DangerHover]; }
QColor Theme::DangerPressedColor() const { return m_currentColors[DangerPressed]; }
QColor Theme::InfoColor() const { return m_currentColors[Info]; }
QColor Theme::FillFaint() const { return m_currentColors[FillFaintSlot]; }
QColor Theme::FillHover() const { return m_currentColors[FillHoverSlot]; }
QColor Theme::FillPressed() const { return m_currentColors[FillPressedSlot]; }
QColor Theme::BorderColor() const { return m_currentColors[Border]; }
QColor Theme::Hairline() const { return m_currentColors[HairlineSlot]; }
QColor Theme::HairlineStrong() const { return m_currentColors[HairlineStrongSlot]; }
QColor Theme::GlassTint() const { return m_currentColors[GlassTintSlot]; }
QColor Theme::TopHighlight() const { return m_currentColors[TopHighlightSlot]; }
QColor Theme::ShadowColor() const { return m_currentColors[Shadow]; }
QColor Theme::OverlayTint() const { return m_currentColors[OverlayTintSlot]; }
QColor Theme::InverseSurfaceColor() const { return m_currentColors[InverseSurface]; }
QColor Theme::InverseTextColor() const { return m_currentColors[InverseText]; }
QColor Theme::InverseBorderColor() const { return m_currentColors[InverseBorder]; }
QColor Theme::ScrimColor() const { return m_currentColors[Scrim]; }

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

int Theme::TransitionDuration() const
{ return m_transitionDuration >= 0 ? m_transitionDuration : DurationNormal(); }

void Theme::SetTransitionDuration(int value)
{
    const int clamped = value < 0 ? -1 : value;
    if (m_transitionDuration == clamped) return;
    m_transitionDuration = clamped;
    if (m_transitionDuration == 0 && m_paletteTransitioning)
    {
        if (m_transitionTimer) m_transitionTimer->stop();
        m_fromColors = m_toColors;
        m_currentColors = m_toColors;
        Q_EMIT paletteChanged();
        SetPaletteTransitioning(false);
    }
    Q_EMIT motionChanged();
}

void Theme::ResetTransitionDuration()
{ SetTransitionDuration(-1); }

QStringList Theme::availablePresets() const
{
    QStringList ids;
    for (const auto& entry : tokens::kPresets) ids.append(FromView(entry.id));
    return ids;
}

void Theme::applyPreset(const QString& preset)
{
    const QString id = preset.toLower();
    const auto it = std::find_if(tokens::kPresets.begin(), tokens::kPresets.end(), [&id](const tokens::Preset& entry) {
        return id == FromView(entry.id);
    });
    if (it == tokens::kPresets.end()) return;

    m_fontFamily.clear();
    m_monoFontFamily.clear();
    m_fontSizeMicro = it->fontSizeMicro;
    m_fontSizeSmall = it->fontSizeSmall;
    m_fontSizeMedium = it->fontSizeMedium;
    m_fontSizeBase = it->fontSizeBase;
    m_fontSizeTitle = it->fontSizeTitle;
    m_fontSizeHero = it->fontSizeHero;
    m_radiusSmall = it->radiusSmall;
    m_radiusMedium = it->radiusMedium;
    m_radiusCard = it->radiusCard;
    m_radiusGlass = it->radiusGlass;
    m_spacingXS = it->spacingXS;
    m_spacingSmall = it->spacingSmall;
    m_spacingMedium = it->spacingMedium;
    m_spacingLarge = it->spacingLarge;
    m_spacingXL = it->spacingXL;
    m_durationFast = it->durationFast;
    m_durationNormal = it->durationNormal;
    m_durationSlow = it->durationSlow;
    m_durationPress = it->durationPress;
    m_durationPopupIn = it->durationPopupIn;
    m_durationPopupOut = it->durationPopupOut;
    m_transitionDuration = -1;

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
