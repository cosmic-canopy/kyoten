// sounding_page.h: what the fixture's page hears, on the web (js/page.js), and nothing natively, where there is no page.
#ifndef SOUNDING_PAGE_H
#define SOUNDING_PAGE_H

#ifdef __EMSCRIPTEN__
// Listens to the page's sound output from now on, printing what js/page.js says; `held` is called once if the output is
// found held back, as a browser holds one until its page's first click. The web build links it from `jsLibraries`.
void sounding_page_listen(void (*held)(void));
#else
static inline void sounding_page_listen(void (*held)(void)) { (void)held; }
#endif

#endif
