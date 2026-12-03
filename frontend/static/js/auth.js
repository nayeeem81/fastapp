$(document).ready(function () {
    const token = localStorage.getItem("access_token");
    const username = localStorage.getItem("username");

    if (token) {
        $("#btnLogin, #btnRegister").hide();
        $("#btnLogout").show();
        $("#userGreeting").text("Hi, " + (username || "User")).show();
    }

    function showAlert(message, type) {
        $("#authAlert")
            .removeClass("d-none alert-success alert-danger")
            .addClass("alert-" + type)
            .text(message);
    }

    $("#signinForm").on("submit", function (e) {
        e.preventDefault();
        $.ajax({
            url: "/api/v1/auth/signin",
            method: "POST",
            contentType: "application/x-www-form-urlencoded",
            data: {
                username: $("#loginUser").val(),
                password: $("#loginPass").val()
            },
            success: function (data) {
                localStorage.setItem("access_token", data.access_token);
                localStorage.setItem("username", $("#loginUser").val());
                window.location.href = "/home";
            },
            error: function (xhr) {
                const msg = xhr.responseJSON?.detail || "Invalid username or password.";
                showAlert(msg, "danger");
            }
        });
    });

    $("#registerForm").on("submit", function (e) {
        e.preventDefault();
        $.ajax({
            url: "/api/v1/auth/register",
            method: "POST",
            contentType: "application/json",
            data: JSON.stringify({
                email: $("#regEmail").val(),
                username: $("#regUser").val(),
                password: $("#regPass").val()
            }),
            success: function () {
                showAlert("Account created! Redirecting to Sign In...", "success");
                setTimeout(() => { window.location.href = "/signin"; }, 1200);
            },
            error: function (xhr) {
                const msg = xhr.responseJSON?.detail || "Registration failed.";
                showAlert(msg, "danger");
            }
        });
    });
});

function logoutUser() {
    const token = localStorage.getItem("access_token");
    $.ajax({
        url: "/api/v1/auth/logout",
        method: "POST",
        headers: token ? { "Authorization": "Bearer " + token } : {},
        complete: function () {
            localStorage.removeItem("access_token");
            localStorage.removeItem("username");
            window.location.href = "/signin";
        }
    });
}