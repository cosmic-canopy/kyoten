// js/page.js: what the page's sound output plays, as the browser hears it, printed for the case that holds it
// (sounding_tests.kama). The package mixes on the browser's audio thread, where nothing of the game's can read a sample,
// so each channel of its node is read through an AnalyserNode, as @kama/audio's examples/loop reads its own. The node is
// found in the package's own table, `$kamaAudioTable`, so neither the package nor the engine carries a hook for it.
//
//   page: output suspended        the state of the node's context, once the node is there and each time it changes
//   page: heard 0|50              left and right in thousandths, each time both have held one level for 2,048 samples and
//                                 it is not the last one printed
//
// The fixture's files hold one steady level each, so what is heard is a number.
mergeInto(LibraryManager.library, {
  sounding_page_listen__deps: ['$kamaAudioTable'],
  sounding_page_listen: function (held) {
    var window = 2048, tick = 50;
    var node = null, ears = [], state = '', last = '', waited = 0;
    function find() {
      var table = kamaAudioTable();
      for (var k in table) { if (table[k] instanceof AudioWorkletNode) node = table[k]; }
      if (!node) return;
      var split = new ChannelSplitterNode(node['context'], { 'numberOfOutputs': 2 });
      node['connect'](split);
      for (var c = 0; c < 2; c++) {
        ears[c] = new AnalyserNode(node['context'], { 'fftSize': window });
        split['connect'](ears[c], c);
      }
    }
    // The level a channel has held for a whole window, in thousandths, or null.
    function level(ear) {
      var s = new Float32Array(window), lo = Infinity, hi = -Infinity;
      ear['getFloatTimeDomainData'](s);
      for (var i = 0; i < s.length; i++) { lo = Math.min(lo, s[i]); hi = Math.max(hi, s[i]); }
      return hi - lo < 0.0005 ? Math.round(hi * 1000) : null;
    }
    setInterval(function () {
      if (!node) find();
      if (!node) return;
      var now = node['context']['state'];
      if (now !== state) { state = now; out('page: output ' + state); }
      if (state === 'suspended') {
        // Held for half a second: a start takes less, so the browser is waiting for a click.
        waited++;
        if (waited === 10) {{{ makeDynCall('v', 'held') }}}();
        return;
      }
      waited = 0;
      var left = level(ears[0]), right = level(ears[1]);
      if (left === null || right === null) return;
      var heard = left + '|' + right;
      if (heard !== last) { last = heard; out('page: heard ' + heard); }
    }, tick);
  },
});
