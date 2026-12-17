#!/usr/bin/env python3
"""Repair Godot 4.7.2's duplicate provider authority in this preview APK only.

The direct exporter incorrectly rewrites the AndroidX startup authority to the
same string as FileProvider. Preserve all resource indexes and attributes; change
only the distinct startup authority string in the UTF-16 binary XML string pool.
Fail closed on an unexpected manifest layout or application ID.
"""
import struct
import sys
import zipfile
from pathlib import Path

APP = 'com.duffpowell.duffquest.fulldaypreview'
FILE = APP + '.fileprovider'
START = APP + '.androidx-startup'

def repair(data: bytes) -> tuple[bytes, bool]:
    kind, head, total = struct.unpack_from('<HHI', data)
    if (kind, head, total) != (3, 8, len(data)):
        raise ValueError('unexpected binary XML header')
    kind, head, size = struct.unpack_from('<HHI', data, 8)
    count, styles, flags, start, style_start = struct.unpack_from('<IIIII', data, 16)
    if (kind, head, styles, flags, style_start) != (1, 28, 0, 0, 0):
        raise ValueError('unexpected string pool layout')
    offsets = struct.unpack_from(f'<{count}I', data, 36)
    strings = []
    for offset in offsets:
        at = 8 + start + offset
        length, = struct.unpack_from('<H', data, at)
        if length & 0x8000:
            raise ValueError('unsupported long string')
        strings.append(data[at+2:at+2+2*length].decode('utf-16le'))
    providers = {}
    uses = {}
    package = None
    pos = 8 + size
    while pos < len(data):
        chunk_type, chunk_head, chunk_size = struct.unpack_from('<HHI', data, pos)
        if chunk_size < chunk_head or pos + chunk_size > len(data):
            raise ValueError('invalid XML chunk')
        if chunk_type == 0x102:
            _, tag, attr_start, attr_size, attr_count, *_ = struct.unpack_from('<IIHHHHHH', data, pos+16)
            if attr_size != 20:
                raise ValueError('unexpected attribute size')
            attrs = {}
            for i in range(attr_count):
                off = pos+16+attr_start+i*attr_size
                _, name, raw, _, _, typ, val = struct.unpack_from('<IIIHBBI', data, off)
                if typ == 3:
                    if raw not in (val, 0xffffffff):
                        raise ValueError('unexpected string attribute')
                    attrs[strings[name]] = (strings[val], val)
                    uses[val] = uses.get(val, 0) + 1
            if strings[tag] == 'manifest':
                package = attrs.get('package', ('', -1))[0]
            if strings[tag] == 'provider' and 'name' in attrs and 'authorities' in attrs:
                providers[attrs['name'][0]] = attrs['authorities']
        pos += chunk_size
    if package != APP:
        raise ValueError('not the isolated preview package')
    primary = providers.get('androidx.core.content.FileProvider')
    startup = providers.get('androidx.startup.InitializationProvider')
    if primary is None or startup is None or primary[0] != FILE:
        raise ValueError('unexpected provider declarations')
    if startup[0] == START:
        return data, False
    if startup[0] != FILE or startup[1] == primary[1] or uses[startup[1]] != 1:
        raise ValueError('shared or unexpected startup authority index; refusing to patch')
    strings[startup[1]] = START
    payload = bytearray()
    new_offsets = []
    for text in strings:
        raw = text.encode('utf-16le')
        new_offsets.append(len(payload))
        payload += struct.pack('<H', len(raw)//2) + raw + b'\0\0'
    payload += b'\0' * (-len(payload) % 4)
    new_start = 28 + 4*count
    new_size = new_start + len(payload)
    pool = struct.pack('<HHIIIIII', 1, 28, new_size, count, 0, 0, new_start, 0)
    pool += struct.pack(f'<{count}I', *new_offsets) + payload
    tail = data[8+size:]
    result = struct.pack('<HHI', 3, 8, 8+len(pool)+len(tail)) + pool + tail
    return result, True

def main() -> None:
    source, dest = map(Path, sys.argv[1:])
    if source.resolve() == dest.resolve() or dest.exists():
        raise ValueError('output must be a new path')
    with zipfile.ZipFile(source) as inp:
        data, changed = repair(inp.read('AndroidManifest.xml'))
        with zipfile.ZipFile(dest, 'w') as out:
            for info in inp.infolist():
                out.writestr(info, data if info.filename == 'AndroidManifest.xml' else inp.read(info))
    print('Preview startup authority:', 'repaired' if changed else 'already distinct')

if __name__ == '__main__':
    main()
