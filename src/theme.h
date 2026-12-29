#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QProcess>
#include <QTimer>

// Follows Omarchy's active colours.toml and Hyprland's rounding. Every UI
// colour comes from here, so switching themes retints the app live.
class Theme : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString accent READ accent NOTIFY changed)
    Q_PROPERTY(QString accentForeground READ accentForeground NOTIFY changed)
    Q_PROPERTY(bool dark READ dark NOTIFY changed)
    Q_PROPERTY(QString window READ window NOTIFY changed)
    Q_PROPERTY(QString surface READ surface NOTIFY changed)
    Q_PROPERTY(QString sunken READ sunken NOTIFY changed)
    Q_PROPERTY(QString border READ border NOTIFY changed)
    Q_PROPERTY(QString foreground READ foreground NOTIFY changed)
    Q_PROPERTY(QString secondary READ secondary NOTIFY changed)
    Q_PROPERTY(QString muted READ muted NOTIFY changed)
    Q_PROPERTY(QString dim READ dim NOTIFY changed)
    Q_PROPERTY(QString faint READ faint NOTIFY changed)
    Q_PROPERTY(QString selection READ selection NOTIFY changed)
    Q_PROPERTY(QString danger READ danger NOTIFY changed)
    Q_PROPERTY(QString dangerSurface READ dangerSurface NOTIFY changed)
    Q_PROPERTY(QString warning READ warning NOTIFY changed)
    Q_PROPERTY(QString success READ success NOTIFY changed)
    Q_PROPERTY(int radius READ radius NOTIFY changed)

public:
    explicit Theme(const QString &currentDirectory = {}, QObject *parent = nullptr, const QString &hyprctl = {});
    ~Theme() override;

    QString accent() const { return m_accent; }
    QString accentForeground() const;
    bool dark() const { return m_dark; }
    QString window() const { return m_window; }
    QString surface() const { return m_surface; }
    QString sunken() const { return m_sunken; }
    QString border() const { return m_border; }
    QString foreground() const { return m_foreground; }
    QString secondary() const { return m_secondary; }
    QString muted() const { return m_muted; }
    QString dim() const { return m_dim; }
    QString faint() const { return m_faint; }
    QString selection() const { return m_selection; }
    QString danger() const { return m_danger; }
    QString dangerSurface() const { return m_dangerSurface; }
    QString warning() const { return m_warning; }
    QString success() const { return m_success; }
    int radius() const { return m_radius; }

    static QString readAccent(const QString &path);

signals:
    void changed();

private:
    void reload();
    void refreshRounding();

    QString m_directory;
    QString m_accent = "#FFD60A";
    bool m_dark = true;
    QString m_window = "#0e0e10";
    QString m_surface = "#16161b";
    QString m_sunken = "#101014";
    QString m_border = "#2c2c34";
    QString m_foreground = "#d8d8de";
    QString m_secondary = "#c8c8d0";
    QString m_muted = "#9a9aa2";
    QString m_dim = "#7a7a84";
    QString m_faint = "#6a6a72";
    QString m_selection = "#2a2a33";
    QString m_danger = "#d08080";
    QString m_dangerSurface = "#332024";
    QString m_warning = "#d8a050";
    QString m_success = "#8fbf7f";
    QFileSystemWatcher m_watcher;
    QTimer m_debounce;
    QString m_hyprctl;
    int m_radius = 0;
    QProcess m_roundingProcess;
    QTimer m_roundingPoll, m_roundingTimeout;
};
