<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light">
    <title>Reset password · Raj Silver Industries</title>
    <style>
        :root { font-family: Inter, ui-sans-serif, system-ui, sans-serif; color: #202020; background: #f3f4f6; }
        * { box-sizing: border-box; }
        body { min-height: 100vh; margin: 0; display: grid; place-items: center; padding: 24px; }
        main { width: min(100%, 440px); padding: 32px; border: 1px solid #e0e4ea; border-radius: 22px; background: white; box-shadow: 0 12px 40px #20202010; }
        .mark { width: 52px; height: 52px; display: grid; place-items: center; border-radius: 16px; background: #202020; color: white; font-size: 25px; }
        h1 { margin: 24px 0 8px; font-size: 24px; }
        p { color: #6b7487; line-height: 1.5; }
        label { display: block; margin: 18px 0 7px; color: #596173; font-size: 13px; font-weight: 650; }
        input { width: 100%; min-height: 48px; padding: 12px 14px; border: 1px solid #e0e4ea; border-radius: 12px; font: inherit; }
        button { width: 100%; min-height: 50px; margin-top: 22px; border: 0; border-radius: 12px; background: #202020; color: white; font: inherit; font-weight: 700; cursor: pointer; }
        button:disabled { opacity: .6; cursor: wait; }
        #status { min-height: 22px; margin-top: 14px; font-size: 13px; }
        #status.error { color: #c62836; } #status.success { color: #087b55; }
    </style>
</head>
<body>
<main>
    <div class="mark" aria-hidden="true">◇</div>
    <h1>Choose a new password</h1>
    <p>Set a new password for your Raj Silver Industries account. You can return to the app after it is updated.</p>
    <form id="reset-form">
        <input type="hidden" id="reset-token" value="{{ $token }}">
        <label for="email">Email address</label>
        <input id="email" type="email" value="{{ request('email') }}" autocomplete="username" required>
        <label for="password">New password</label>
        <input id="password" type="password" minlength="12" autocomplete="new-password" required>
        <label for="confirmation">Confirm new password</label>
        <input id="confirmation" type="password" minlength="12" autocomplete="new-password" required>
        <button id="submit" type="submit">Update password</button>
        <div id="status" role="status" aria-live="polite"></div>
    </form>
</main>
<script>
    const form = document.getElementById('reset-form');
    const button = document.getElementById('submit');
    const status = document.getElementById('status');
    form.addEventListener('submit', async (event) => {
        event.preventDefault();
        status.textContent = '';
        status.className = '';
        button.disabled = true;
        try {
            const response = await fetch(@json(url('/api/v1/reset-password')), {
                method: 'POST',
                headers: { 'Accept': 'application/json', 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    token: document.getElementById('reset-token').value,
                    email: document.getElementById('email').value,
                    password: document.getElementById('password').value,
                    password_confirmation: document.getElementById('confirmation').value
                })
            });
            const result = await response.json();
            if (!response.ok) {
                const firstError = Object.values(result.errors || {}).flat()[0];
                throw new Error(firstError || result.message || 'The reset request could not be completed.');
            }
            form.reset();
            status.textContent = 'Password updated. Return to the Raj Silver app and sign in.';
            status.className = 'success';
        } catch (error) {
            status.textContent = error.message || 'Could not reach the server. Try again.';
            status.className = 'error';
        } finally {
            button.disabled = false;
        }
    });
</script>
</body>
</html>
