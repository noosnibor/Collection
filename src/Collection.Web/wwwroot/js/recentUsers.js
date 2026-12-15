/* "Recent on this computer" on the sign-in page.
   Keeps the last few people who signed in on THIS browser (local storage = per browser profile).
   Only the username, display name, role and initials are stored - never a password. */
(function () {
    'use strict';

    var KEY = 'portal-recent-users';
    var MAX = 3;

    function read() {
        try {
            var list = JSON.parse(localStorage.getItem(KEY) || '[]');
            return Array.isArray(list) ? list : [];
        } catch (e) { return []; }
    }

    window.recentUsers = {
        get: function () { return read(); },
        add: function (user) {
            if (!user || !user.username) return;
            var key = String(user.username).toLowerCase();
            var list = read().filter(function (u) { return String(u.username).toLowerCase() !== key; });
            list.unshift(user);
            try { localStorage.setItem(KEY, JSON.stringify(list.slice(0, MAX))); } catch (e) { /* storage blocked */ }
        }
    };
})();
