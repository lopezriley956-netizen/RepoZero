'use strict';
// 统一 24 × 24 描边图标，图形不承担无障碍名称。
const icon = (() => {
  const paths = {
    plus: 'M12 5v14M5 12h14', close:'M6 6l12 12M6 18 18 6',
    arrow:'M4 12h16m-6-6 6 6-6 6', next:'m9 6 6 6-6 6',
    back:'m15 6-6 6 6 6', down:'m6 9 6 6 6-6', up:'m6 15 6-6 6 6',
    check:'m5 12 4.5 4.5 10-10', reset:'M3 4v6h6M3.4 10a9 9 0 1 1 2.1 8',
    undo:'M8 4 2 10l6 6M3 10h11c5 0 7 3 7 9',
    edit:'m4 16 12-12q1.4-1.4 2.8 0L20 5.2q1.4 1.4 0 2.8L8 20l-5 1Zm10-10 4 4',
    bin:'M3 6h18m-12 0V3h6v3M5 6l1 13q0 2 2 2h8q2 0 2-2l1-13m-9 4v7m4-7v7',
    swap:'M3 8h17l-4-4m5 12H4l4 4',
    alert:'M12 8v5m0 3h.01M3 12a9 9 0 1 0 18 0 9 9 0 1 0-18 0',
    clock:'M4 13.5a8 8 0 1 0 16 0 8 8 0 1 0-16 0M10 2h4m-2 4V2m0 8v4l3 1m3-7 2-2',
    moon:'M20.8 14A9 9 0 0 1 10 3.2 9 9 0 1 0 20.8 14Z',
    sun:'M8 12a4 4 0 1 0 8 0 4 4 0 1 0-8 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19m0-14-1.5 1.5m-11 11L5 19',

    plans:'M5 3h14q2 0 2 2v14q0 2-2 2H5q-2 0-2-2V5q0-2 2-2ZM7 8h.01M7 12h.01M7 16h.01M11 8h6m-6 4h6m-6 4h4',
    me:'M8 7a4 4 0 1 0 8 0 4 4 0 1 0-8 0ZM4 20v-1c0-3 3-5 8-5s8 2 8 5v1',
    play:'M7 5.5q0-1.5 1.5-.7l11 6.4q1.2.8 0 1.6l-11 6.4q-1.5.8-1.5-.7Z',
    pause:'M8 5v14m8-14v14', skip:'M4 5.5q0-1.5 1.5-.7l10 6.4q1.2.8 0 1.6l-10 6.4q-1.5.8-1.5-.7ZM20 5v14',
    erase:'M9 5h11q2 0 2 2v10q0 2-2 2H9l-7-7ZM11 9l6 6m0-6-6 6',
    search:'M3 10a7 7 0 1 0 14 0 7 7 0 1 0-14 0m12 5 6 6',
    tools:'M4 7h6m4 0h6M4 17h2m4 0h10M10 7a2 2 0 1 0 4 0 2 2 0 1 0-4 0ZM6 17a2 2 0 1 0 4 0 2 2 0 1 0-4 0Z',
    more:'M5 12h.01M12 12h.01M19 12h.01',
    history:'M3 4v6h6M3.4 10a9 9 0 1 1 2.1 8M12 7v5l3 2',
    stack:'m3 7 9-4 9 4-9 4Zm0 5 9 4 9-4m-18 5 9 4 9-4',
    star:'m12 3 2.6 5.7 6.1.6-4.6 4.4 1.2 6.3-5.3-3-5.3 3 1.2-6.3-4.6-4.4 6.1-.6Z',
    interrupt:'M12 2v9M6 5a9 9 0 1 0 12 0'
  };
  return name => {
    const weight = name === 'more' || name === 'pause' ? 3.6 : 1.9;
    const fill = ['play','skip'].includes(name) ? 'currentColor' : 'none';
    const shape = name === 'train'
      ? '<g transform="rotate(-40 12 12)"><path d="M1 12h2m4 0h10m4 0h2"/><rect x="3" y="5" width="4" height="14" rx="1.6"/><rect x="17" y="5" width="4" height="14" rx="1.6"/></g>'
      : '<path d="' + paths[name] + '"/>';
    return '<svg viewBox="0 0 24 24" aria-hidden="true" class="ic" stroke="currentColor" stroke-width="' + weight + '" fill="' + fill + '" stroke-linecap="round" stroke-linejoin="round">' + shape + '</svg>';
  };
})();
