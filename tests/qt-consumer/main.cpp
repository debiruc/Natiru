#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QVariant>

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    engine.loadFromModule("NatiruConsumer", "Main");
    if (engine.rootObjects().isEmpty()) return 1;

    const auto* button = engine.rootObjects().constFirst();
    return button->property("text").toString().isEmpty() ? 2 : 0;
}
