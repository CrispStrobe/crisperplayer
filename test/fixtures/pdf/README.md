# PDF fixtures for read aloud

All from `source.html`: an original story written for these tests. The
only fonts embedded are DejaVu Serif and DejaVu Serif Bold (Bitstream Vera
license with DejaVu changes in the public domain) and, in
`libreoffice.pdf`, Liberation Sans/Serif Bold (SIL Open Font License 1.1).
`fonts/` in the source means LibreOffice's bundled
`Contents/Resources/fonts/truetype/` folder.

| File | Made with |
|---|---|
| `chromium.pdf` | Chromium `page.pdf({preferCSSPageSize: true, outline: true, tagged: true})`; running header and page numbers come from CSS `@page` margin boxes |
| `chromium-two-columns.pdf` | the same with `column-count: 2` and 10pt text |
| `libreoffice.pdf` | LibreOffice 26.8: HTML → ODT → PDF |
| `object-streams.pdf` | `qpdf --object-streams=generate chromium.pdf` |
| `encrypted-rc4-40.pdf` | `qpdf --allow-weak-crypto --encrypt "" own 40 --` |
| `encrypted-aes-128.pdf` | `qpdf --encrypt "" own 128 --use-aes=y --` |
| `encrypted-aes-256.pdf` | `qpdf --encrypt "" own 256 --` |
| `password.pdf` | `qpdf --encrypt secret own 256 --` (needs a password to open) |

The encrypted files open with an empty user password; only their owner
password (`own`) differs.
