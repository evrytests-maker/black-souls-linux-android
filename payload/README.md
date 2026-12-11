# Local game and RTP files go here. Nothing except this README is committed.
#
# Expected layout (either game folder may be omitted):
#
# payload/
#   Black Souls I/
#     Game.ini
#     Data/Scripts.rvdata2
#   Black Souls II + 3 DLC/
#     Game.ini
#     Data/Scripts.rvdata2
#   mkxp-z/
#     RTP/RPGVXAce/
#     patches/Black Souls II/       # optional, for the local BS2 video patch
#
# Then run:
#   ./dist/Black-Souls-Community-*-x86_64.AppImage install "$PWD/payload"
#
# The installer creates symlinks and never modifies these source files.
