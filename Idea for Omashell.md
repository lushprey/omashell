Idea for Omashell:

A way to install the Omarchy experience in any arch.

Install dependencies.

Install shell commands in /bin

Because the commands expect Omarchy paths, it must be configured in a way it can access shell

Omarchy files to keep for shell:

/bin

/default

/shell

/icons

/config/omarchy -> .config
qhat ios $oamrchy path in omathy
/config (optional merge through installer) -> .config

The package must be indepentent an it should be easy to uninstall without leaving left-over files.

Left-over files are /default, /shell, /bin/(only omarchy commands)

Icons can be left because they are distro indepentent and we dont touch .config files


Env variables that need to be configured (we have to filter what ones are important and which ones not)
 - $OMARCHY_BIN_DIR
 - $OMARCHY_BOOT_ESP
 - $OMARCHY_BOOT_SYSTEMD_PACKAGE
 - $OMARCHY_BROWSER_POLICY_DIRS
 - $OMARCHY_FASTFETCH_DIR
 - $OMARCHY_IMAGE_BOOT_REBUILD
 - $OMARCHY_INSTALL
 - $OMARCHY_INSTALL_LOG_FILE
 - $OMARCHY_KMSCON_FACE
 - $OMARCHY_KMSCON_XKB
 - $OMARCHY_OEM_COLOR
 - $OMARCHY_OEM_EULA
 - $OMARCHY_OEM_NAME
 - $OMARCHY_PACKAGED_THEMES_PATH
 - $OMARCHY_PACMAN_CMDLINE
 - $OMARCHY_PATH
 - $OMARCHY_PKG_QUEUE_FILE
 - $OMARCHY_PROC_ROOT
 - $OMARCHY_ROOT
 - $OMARCHY_SCREENSHOT_DIR
 - $OMARCHY_SERVICE_QUEUE_FILE
 - $OMARCHY_SETS_PATH
 - $OMARCHY_SETUP_CONTEXT
 - $OMARCHY_SYS_ROOT
 - $OMARCHY_THEME_SKIP_BACKGROUND
 - $OMARCHY_THEMES_PATH
 - $OMARCHY_THEME_SYNC_FROM
 - $OMARCHY_UPDATE_LOCK_FD
 - $OMARCHY_USER_EMAIL
 - $OMARCHY_USER_NAME
 - $OMARCHY_V4L2_RELAYD_BIN