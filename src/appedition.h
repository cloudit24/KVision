#ifndef APPEDITION_H
#define APPEDITION_H

#include <QString>

// Edition name set in CMakeLists.txt (APP_EDITION), e.g. "Station".
// Display only: the package, command and settings folder keep the plain app name.
inline QString appEdition()
{
#if defined(APP_EDITION)
    return QStringLiteral(APP_EDITION);
#else
    return QString();
#endif
}

// " (Station)", or an empty string when no edition is set.
inline QString appEditionSuffix()
{
    const QString edition = appEdition();
    return edition.isEmpty() ? QString() : QStringLiteral(" (%1)").arg(edition);
}

#endif // APPEDITION_H
