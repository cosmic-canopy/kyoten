# Third-party notices

kyoten is licensed MIT OR Apache-2.0 (`LICENSE-MIT`, `LICENSE-APACHE` at the repository's root). This file holds the
notices of other people's code that a program built on kyoten contains, which travel with every copy of that program.

## musl's math functions, through `reproducible-float`

kyoten's manifest declares `"reproducible-float": true`, so a simulation gives the same bits on every target
(frame-phases.md § Decided). kama then compiles 14 of `std::math`'s functions (`sin`, `cos`, `tan`, `asin`, `acos`,
`atan`, `exp`, `log`, `log2`, `log10`, `cbrt`, `pow`, `atan2` and `hypot`, in both widths) from musl 1.2.6 into every
program built on kyoten, natively and on wasm (kama `docs/targets.md`, "And its notices"). The key propagates from a
dependency, so every game built on kyoten is built with it, and kama's documentation says that a program built with
the key carries three notices: musl's MIT licence, Sun Microsystems' notice and Arm's MIT notice (since kama
`64c7e2d2`, 2026-11-09; it named only musl's before, KY-38). The header's notices are the same at kama `64c7e2d2` as at
0.9.876.

The text below is copied verbatim from kama's `include/kama_libm.h` (kama 0.9.876), which kama generates from musl's
sources: first its first comment, musl's licence, then the notices that header keeps above the code that carries
them. Sun's notice asks that it be preserved.

### musl

```
musl as a whole is licensed under the following standard MIT license:

----------------------------------------------------------------------
Copyright © 2005-2020 Rich Felker, et al.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
----------------------------------------------------------------------

Much of the math library code (src/math/* and src/complex/*) is
Copyright © 1993,2004 Sun Microsystems or
Copyright © 2003-2011 David Schultz or
Copyright © 2003-2009 Steven G. Kargl or
Copyright © 2003-2009 Bruce D. Evans or
Copyright © 2008 Stephen L. Moshier or
Copyright © 2017-2018 Arm Limited
and labelled as such in comments in the individual source files. All
have been licensed under extremely permissive terms.
```

### Sun Microsystems

The header carries this notice in three forms, above the code each covers.

```
====================================================
Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.

Developed at SunPro, a Sun Microsystems, Inc. business.
Permission to use, copy, modify, and distribute this
software is freely granted, provided that this notice
is preserved.
====================================================
```

```
====================================================
Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.

Developed at SunSoft, a Sun Microsystems, Inc. business.
Permission to use, copy, modify, and distribute this
software is freely granted, provided that this notice
is preserved.
====================================================
```

```
====================================================
Copyright 2004 Sun Microsystems, Inc.  All Rights Reserved.

Permission to use, copy, modify, and distribute this
software is freely granted, provided that this notice
is preserved.
====================================================
```

### Arm

The header carries this notice in two forms, above the code each covers. Both are under the MIT licence, whose text
is musl's above.

```
Copyright (c) 2017-2018, Arm Limited.
SPDX-License-Identifier: MIT
```

```
Copyright (c) 2018, Arm Limited.
SPDX-License-Identifier: MIT
```

## WebKit's dynamics compressor kernel, through `@kama/audio`

A game that sounds is built with `@kama/audio`, whose `DynamicsCompressorNode`'s kernel is derived from WebKit's
`DynamicsCompressorKernel` as Chromium carries it, `third_party/blink/renderer/platform/audio/dynamics_compressor.cc`.
The package's render carries it whatever nodes a game makes, natively and on the web. A game with no sound links none of
the package, and carries none of it. The text below is the notice that file carries, copied verbatim from the package's
own `THIRD-PARTY-NOTICES.md`, which also says why miniaudio, its native device, asks for no notice.

```
Copyright (C) 2011 Google Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

1.  Redistributions of source code must retain the above copyright
    notice, this list of conditions and the following disclaimer.
2.  Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in the
    documentation and/or other materials provided with the distribution.
3.  Neither the name of Apple Computer, Inc. ("Apple") nor the names of
    its contributors may be used to endorse or promote products derived
    from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY APPLE AND ITS CONTRIBUTORS "AS IS" AND ANY
EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL APPLE OR ITS CONTRIBUTORS BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```
