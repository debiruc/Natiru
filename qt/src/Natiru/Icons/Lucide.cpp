#include "Natiru/Icons/Lucide.h"

#include "Natiru/Core/Theme.h"

#include <QFontDatabase>

#include <mutex>

namespace natiru
{

namespace
{

QString LoadLucideFont()
{
    static std::once_flag once;
    static QString family;
    std::call_once(once, []() {
        const int id = QFontDatabase::addApplicationFont(QStringLiteral(":/natiru/icons/lucide.ttf"));
        if (id >= 0)
        {
            const QStringList families = QFontDatabase::applicationFontFamilies(id);
            if (!families.isEmpty()) family = families.constFirst();
        }
    });
    return family;
}

struct LucideRegistrar
{
    LucideRegistrar() { Theme::RegisterIconFontLoader(&LoadLucideFont); }
};

const LucideRegistrar g_lucideRegistrar;

} // namespace

Lucide::Lucide(QObject* parent) : QObject(parent)
{ LoadLucideFont(); }

QString Lucide::FontFamily()
{ return LoadLucideFont(); }

QString Lucide::glyph(int icon) const
{ return icon > 0 ? QString(QChar(static_cast<char16_t>(icon))) : QString(); }

} // namespace natiru
