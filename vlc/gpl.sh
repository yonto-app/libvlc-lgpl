# Sourced by each libVLC build: which of VLC's plugins are made from a GPL source file. Some of VLC 3's own modules are
# still GPL (Lua, the Real RTSP access, the Dolby Surround and mono channel mixers, the dummy interface, the exporters),
# and leaving out the GPL contribs does not leave them out.

# A file is GPL when it names the GPL and neither the LGPL nor the GNU Library GPL.
is_gpl() {
  [ -f "$1" ] && grep -q -E 'GNU General Public License|GNU GPL' "$1" && ! grep -q -E 'Lesser General Public|Library General Public|LGPL' "$1"
}

# read_libraries <vlc build>: what every library in modules/ is made from, "name: sources | libraries" to a line, asked of
# make once: it takes a third of a second to read that Makefile, which has over 300 plugins.
read_libraries() {
  [ "${_libraries_of:-}" = "$1" ] && return
  _libraries="$(make -s -C "$1/modules" -f Makefile -f /dev/stdin print_libraries <<MAKE
print_libraries: ; @:
\$(foreach l,$(sed -n -E 's/^(nodist_)?([A-Za-z0-9_]+_la)_(SOURCES|LIBADD) *=.*/\2/p' "$1/modules/Makefile" | sort -u | tr '\n' ' '),\$(info \$l: \$(\$l_SOURCES) \$(nodist_\$l_SOURCES) | \$(\$l_LIBADD)))
MAKE
)"
  [ -n "$_libraries" ] || { echo "cannot read what $1/modules is made from" >&2; exit 1; }
  _libraries_of="$1"
}

# sources_of <vlc source> <vlc build> <library.la>: the sources a library in modules/ is made from, its in-tree
# convenience libraries' included.
sources_of() {
  _vlc="$1" _build="$2"
  _canonical="$(echo "$3" | sed 's/[^a-zA-Z0-9_]/_/g')"
  read_libraries "$_build"
  _vars="$(echo "$_libraries" | sed -n "s/^$_canonical: //p")"
  for _source in ${_vars%%|*}; do
    echo "$_vlc/modules/$_source"
  done
  for _lib in ${_vars#*|}; do
    case "$_lib" in
      *.la) [ "$(basename "$_lib")" = "$_lib" ] && (sources_of "$_vlc" "$_build" "$_lib") ;;
    esac
  done
}

# gpl_sources_of <vlc source> <vlc build> <plugin>: the GPL files among a plugin's sources, named from the source folder.
gpl_sources_of() {
  for _file in $(sources_of "$1" "$2" "$3.la"); do
    is_gpl "$_file" && echo "${_file#"$1"/}"
  done
  true
}

# gpl_core_sources <vlc source>: the GPL files among libvlccore's and libvlc's own.
gpl_core_sources() {
  for _file in "$1"/src/*.c "$1"/src/*/*.c "$1"/lib/*.c; do
    is_gpl "$_file" && echo "${_file#"$1"/}"
  done
  true
}

# gpl_plugins <vlc source> <vlc build>: the name of each plugin in modules/ made from a GPL source (`dummy` for
# libdummy_plugin), one to a line.
gpl_plugins() {
  read_libraries "$2"
  find "$2/modules" -name .libs -prune -o -name 'lib*_plugin.la' -print | while read -r _plugin; do
    _name="$(basename "$_plugin" .la)"
    [ -z "$(gpl_sources_of "$1" "$2" "$_name")" ] || echo "$_name" | sed 's/^lib//; s/_plugin$//'
  done
}

# remove_gpl_plugins <vlc source> <vlc build> <plugins folder>: deletes the static plugins made from a GPL source,
# naming each, before they are linked into one library.
remove_gpl_plugins() {
  read_libraries "$2"
  read_libraries "$2"
  find "$3" -name 'lib*_plugin.a' | while read -r _plugin; do
    _gpl="$(gpl_sources_of "$1" "$2" "$(basename "$_plugin" .a)" | tr '\n' ' ')"
    if [ -n "$_gpl" ]; then
      echo "GPL, left out: $(basename "$_plugin" .a): $_gpl"
      rm "$_plugin"
    fi
  done
}
