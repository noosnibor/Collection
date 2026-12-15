/* Sign-in page helpers (plain JS so they work with or without a live Blazor circuit). */
(function () {
    'use strict';

    // Eye button: show / hide the password.
    // One delegated listener on the document, so it keeps working after Blazor re-renders the form.
    // The button names its target input with data-toggle-password="#password" (see Login.razor).
    document.addEventListener('click', function (e) {
        var btn = e.target.closest && e.target.closest('[data-toggle-password]');
        if (!btn) return;
        var input = document.querySelector(btn.getAttribute('data-toggle-password'));
        if (!input) return;
        var show = input.type === 'password';          // currently hidden -> reveal it
        input.type = show ? 'text' : 'password';
        // Swap the open / crossed-out eye icons and update the accessible label.
        var on = btn.querySelector('.lk-eye__on'), off = btn.querySelector('.lk-eye__off');
        if (on) on.hidden = show;
        if (off) off.hidden = !show;
        var label = show ? 'Hide password' : 'Show password';
        btn.setAttribute('aria-label', label);
        btn.setAttribute('title', label);
        input.focus();                                 // keep typing without clicking back into the box
    });

    // Safety net: if the form is submitted natively (Blazor not attached yet), the server would answer with the
    // "POST request does not specify which form" error. Stop that; Blazor's own handler already prevents default
    // when it is connected, so this never interferes with a normal sign-in.
    document.addEventListener('submit', function (e) {
        if (e.target && e.target.classList && e.target.classList.contains('lk-form') && !e.defaultPrevented) {
            e.preventDefault();
        }
    });
})();
