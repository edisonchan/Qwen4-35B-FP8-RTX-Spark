# Third-party licenses

This release bundles three prebuilt native ARM64 libraries that the engine loads at run time for
the optional vision and structured-output support. Each is redistributed in **binary** form under
its own permissive licence. Where a licence requires its notice to be reproduced in the
documentation or materials that accompany a binary distribution, that notice is reproduced in full
below. None of the three is copyleft, and no GPLv2+ FFmpeg/x264/x265/vmaf binary is included (the
packager's GPL guard enforces this).

The exact bytes of each DLL are pinned in `third_party\optional-libs\vision-libs.lock.json`.

---

## `turbojpeg.dll` — libjpeg-turbo 3.1.4.1 (TurboJPEG)

- Upstream: <https://github.com/libjpeg-turbo/libjpeg-turbo>
- Licences: the **IJG (Independent JPEG Group) License** *and* the **Modified (3-clause) BSD
  License**. The TurboJPEG API wraps the libjpeg API, so in the context of `turbojpeg.dll` both
  apply. (Some libjpeg-turbo modules are additionally under the zlib licence; taken as a whole,
  libjpeg-turbo's terms are subsumed by the IJG and Modified BSD Licences.)

Per clause 2 of the IJG License, this product includes software developed by the Independent JPEG
Group:

> This software is based in part on the work of the Independent JPEG Group.

Per clause 2 of the Modified (3-clause) BSD License, a binary distribution must reproduce the
copyright notice, conditions and disclaimer, which are:

```text
Copyright (C) 2009-2026 D. R. Commander
Copyright (C) 2018-2023 Randy <randy408@protonmail.com>

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

- Redistributions of source code must retain the above copyright notice,
  this list of conditions and the following disclaimer.
- Redistributions in binary form must reproduce the above copyright notice,
  this list of conditions and the following disclaimer in the documentation
  and/or other materials provided with the distribution.
- Neither the name of the libjpeg-turbo Project nor the names of its
  contributors may be used to endorse or promote products derived from this
  software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS",
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.
```

---

## `webpdecoder.dll` — libwebp 1.6.0 (decoder)

- Upstream: <https://github.com/webmproject/libwebp>
- Licence: **BSD 3-clause**, Copyright (c) 2010, Google Inc.

A binary distribution must reproduce the copyright notice, conditions and disclaimer, which are:

```text
Copyright (c) 2010, Google Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are
met:

  * Redistributions of source code must retain the above copyright
    notice, this list of conditions and the following disclaimer.

  * Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

  * Neither the name of Google nor the names of its contributors may
    be used to endorse or promote products derived from this software
    without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

---

## `tfgrammar.dll` — TensorFold grammar

- Upstream: <https://github.com/ashhart/TensorFold>
- Licence: **Apache License 2.0**. Per the TensorFold `NOTICE`, "TensorFold is licensed under the
  Apache License, Version 2.0 from 0.6.0" (Copyright 2026 TensorFold contributors). The full
  Apache-2.0 text is the `LICENSE` file at the root of this distribution; `tfgrammar.dll` is
  redistributed under it.

---

*The model weights are not redistributed by this project; see `NOTICE.md`.*
