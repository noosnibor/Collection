/* Portal home: pressing "/" focuses the application search box (when one is on the page
   and the user is not already typing in a field). */
(function () {
    'use strict';
    document.addEventListener('keydown', function (e) {
        if (e.key !== '/' || e.ctrlKey || e.metaKey || e.altKey) return;
        var t = e.target;
        if (t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName))) return;
        var box = document.querySelector('[data-portal-search]');
        if (!box) return;
        e.preventDefault();
        box.focus();
    });
})();
