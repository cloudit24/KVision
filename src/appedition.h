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

// Release number of this edition: 2 for the release tagged "v3.1.1-station.2".
inline int appEditionRelease()
{
#if defined(APP_EDITION_RELEASE)
    return APP_EDITION_RELEASE;
#else
    return 0;
#endif
}

// GitHub "owner/name" that publishes this edition's releases; used by the update check.
inline QString appRepository()
{
#if defined(APP_REPOSITORY)
    return QStringLiteral(APP_REPOSITORY);
#else
    return QString();
#endif
}

#endif // APPEDITION_H
