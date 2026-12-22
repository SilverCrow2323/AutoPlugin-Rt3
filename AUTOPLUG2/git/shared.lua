-- Constants
APP_REPO = "SilverCrow2323"
APP_PROJECT = "AutoPlugin-Rt3"
APP_FOLDER = "AUTOPLUG2"

-- the same as VERSION in .github/workflows/release-vita.yml: the app compares it with the releases
APP_RELEASE = "3.0.0-beta.10"

APP_VERSION_MAJOR = 0x03 -- major.minor
APP_VERSION_MINOR = 0x00
APP_VERSION = ((APP_VERSION_MAJOR << 0x18) | (APP_VERSION_MINOR << 0x10)) -- Union Binary
