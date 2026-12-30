//! Wahoo (R29). Wahoo's Cloud API lets an application in with OAuth 2.0 and PKCE, made for apps
//! that cannot keep a secret: each rider creates an application of their own with "Confidential:
//! No" and types only its Client ID. Wahoo's application settings name the redirect address in
//! advance, so the login always comes back to the same loopback port. Rides go up as FIT files in
//! Wahoo's upload form; Wahoo processes them in the background and RideBack asks after the upload
//! until Wahoo has done so, taking a ride still being processed as accepted.

use std::time::Duration;

use reqwest::StatusCode;

use crate::oauth::{self, Tokens};
use crate::{
    Account, Activity, ActivityUploader, BoxFuture, Browser, Credentials, Field, UploadError,
    Uploaded, base64, cannot_reach, client, describe, pkce, query,
};

const NAME: &str = "Wahoo";
const SITE: &str = "https://api.wahooligan.com";
const CLIENT_ID: &str = "client_id";
const ACCESS_TOKEN: &str = "access_token";
const REFRESH_TOKEN: &str = "refresh_token";
const EXPIRES_AT: &str = "expires_at";
/// The PKCE verifier of the login: Wahoo asks for it again whenever the tokens are renewed, so
/// it is kept with the tokens.
const CODE_VERIFIER: &str = "code_verifier";
/// Reading who logged in and uploading rides is all RideBack asks for.
const SCOPE: &str = "user_read workouts_write";
/// The port the login always comes back to: Wahoo's application settings name the whole redirect
/// address in advance, so it cannot be left to the system to pick a free port. High and rarely
/// used.
const PORT: u16 = 47821;
/// The address the rider adds to the application at developers.wahooligan.com.
pub const REDIRECT_URI: &str = "http://127.0.0.1:47821/orqwa";
/// How often to ask whether Wahoo has processed an upload, and for how many answers. Wahoo
/// usually takes a few seconds and says it may take hours; a ride still being processed is
/// accepted rather than refused.
const POLL: Duration = Duration::from_secs(2);
const POLLS: u32 = 15;
/// Wahoo's app home, where a ride is seen when Wahoo names no workout summary for it.
const APP: &str = "https://app.wahooligan.com/";
/// The link the Wahoo app opens a workout summary at, as Wahoo's shared activity feeds use it.
const SUMMARY: &str = "https://link.wahoofitness.com/apps/wahoo_app/workout_summaries";

// Labels and help are translated by the front end.
// i18n-begin
const FIELDS: &[Field] = &[Field {
    key: CLIENT_ID,
    label: "Client ID",
    secret: false,
}];
// One line: the translation template takes texts line by line.
const HELP: &str = "Create an application at developers.wahooligan.com with Confidential: No, add the redirect URI shown below to it, then copy its Client ID here.";
// i18n-end

/// Uploads to Wahoo.
#[derive(Debug, Clone)]
pub struct Wahoo {
    site: String,
    port: u16,
    poll: Duration,
    polls: u32,
    login_time: Duration,
}

impl Default for Wahoo {
    fn default() -> Self {
        Self::new()
    }
}

impl Wahoo {
    /// Wahoo itself.
    #[must_use]
    pub fn new() -> Self {
        Self::with_site(SITE)
    }

    /// Wahoo at another address, e.g. a stand-in for tests.
    #[must_use]
    pub fn with_site(site: &str) -> Self {
        Self {
            site: site.trim_end_matches('/').to_owned(),
            port: PORT,
            poll: POLL,
            polls: POLLS,
            login_time: oauth::LOGIN_TIME,
        }
    }

    fn token_url(&self) -> String {
        format!("{}/oauth/token", self.site)
    }

    /// The application's id in `credentials`: the only thing the rider types in.
    fn application(credentials: &Credentials) -> Result<String, UploadError> {
        credentials
            .get(CLIENT_ID)
            .map(|value| value.trim().to_owned())
            .filter(|value| !value.is_empty())
            .ok_or_else(|| {
                UploadError::Unauthorized("Enter your Wahoo application's Client ID.".to_owned())
            })
    }

    /// The PKCE verifier of the login the tokens came from.
    fn verifier(credentials: &Credentials) -> Result<String, UploadError> {
        credentials
            .get(CODE_VERIFIER)
            .map(|value| value.trim().to_owned())
            .filter(|value| !value.is_empty())
            .ok_or_else(|| {
                UploadError::Unauthorized(
                    "Connect Wahoo again: its login has no verifier.".to_owned(),
                )
            })
    }

    /// Trades the login's `grant` for the account, keeping the verifier with the tokens.
    async fn account(
        &self,
        id: &str,
        verifier: &str,
        grant: oauth::Grant,
    ) -> Result<Account, UploadError> {
        let (tokens, _) = oauth::request_tokens(
            NAME,
            &self.token_url(),
            &[
                ("client_id", id),
                ("code", &grant.code),
                ("redirect_uri", &grant.redirect_uri),
                ("grant_type", "authorization_code"),
                ("code_verifier", verifier),
            ],
            "",
        )
        .await?;
        let label = self.rider_label(&tokens.access).await;
        let mut credentials = Credentials::from([
            (CLIENT_ID.to_owned(), id.to_owned()),
            (CODE_VERIFIER.to_owned(), verifier.to_owned()),
        ]);
        store(&mut credentials, &tokens);
        Ok(Account { label, credentials })
    }

    /// Who logged in, as Wahoo's user endpoint names them; "Wahoo" when it cannot say, since a
    /// label is no reason to refuse the account.
    async fn rider_label(&self, token: &str) -> String {
        let Ok(http) = client() else {
            return NAME.to_owned();
        };
        let answer = http
            .get(format!("{}/v1/user", self.site))
            .bearer_auth(token)
            .send()
            .await;
        let Ok(answer) = answer else {
            return NAME.to_owned();
        };
        let Ok(user) = answered(answer).await else {
            return NAME.to_owned();
        };
        let text = |key: &str| {
            user.get(key)
                .and_then(serde_json::Value::as_str)
                .map(str::trim)
                .filter(|value| !value.is_empty())
        };
        let full_name = [text("first"), text("last")]
            .into_iter()
            .flatten()
            .collect::<Vec<_>>()
            .join(" ");
        if full_name.is_empty() {
            text("email").unwrap_or(NAME).to_owned()
        } else {
            full_name
        }
    }

    /// The access token in `credentials`, renewed first if it expires soon. Wahoo invalidates the
    /// old tokens only once a call is made with the new one, so it is renewed right before the
    /// call that needs it, not in the background.
    async fn access_token(&self, credentials: &mut Credentials) -> Result<String, UploadError> {
        let id = Self::application(credentials)?;
        let verifier = Self::verifier(credentials)?;
        let get = |key: &str| credentials.get(key).cloned().unwrap_or_default();
        let tokens = Tokens {
            access: get(ACCESS_TOKEN),
            refresh: get(REFRESH_TOKEN),
            expires_at: get(EXPIRES_AT).parse().unwrap_or(0),
        };
        if !tokens.expiring() {
            return Ok(tokens.access);
        }
        let (renewed, _) = oauth::request_tokens(
            NAME,
            &self.token_url(),
            &[
                ("client_id", &id),
                ("grant_type", "refresh_token"),
                ("refresh_token", &tokens.refresh),
                ("code_verifier", &verifier),
            ],
            &tokens.refresh,
        )
        .await?;
        // Wahoo takes only the newest refresh token from now on: keep the new tokens at once,
        // the verifier staying as it was.
        store(credentials, &renewed);
        Ok(renewed.access)
    }

    /// Sends the FIT file and asks after the upload until Wahoo has processed it, or gives up
    /// waiting and takes it as accepted.
    async fn send(&self, access: &str, activity: &Activity) -> Result<Uploaded, UploadError> {
        let file = format!("data:application/vnd.fit;base64,{}", base64(&activity.fit));
        let filename = format!("{}.fit", activity.external_id);
        let body = query(&[
            ("workout_file_upload[file]", &file),
            ("workout_file_upload[filename]", &filename),
            ("workout_file_upload[workout_name]", &activity.name),
        ]);
        let answer = client()?
            .post(format!("{}/v1/workout_file_uploads", self.site))
            .bearer_auth(access)
            .header(
                reqwest::header::CONTENT_TYPE,
                "application/x-www-form-urlencoded",
            )
            .body(body)
            .send()
            .await
            .map_err(|e| cannot_reach(NAME, &e))?;
        let mut upload = answered(answer).await?;
        let token = upload
            .get("token")
            .and_then(serde_json::Value::as_str)
            .filter(|token| !token.is_empty())
            .map(ToOwned::to_owned)
            .ok_or_else(|| {
                UploadError::Rejected(format!("{NAME} took the ride but named no upload."))
            })?;
        if let Some(uploaded) = Self::processed(&upload, &token)? {
            return Ok(uploaded);
        }
        for _ in 0..self.polls {
            tokio::time::sleep(self.poll).await;
            let answer = client()?
                .get(format!("{}/v1/workout_file_uploads/{token}", self.site))
                .bearer_auth(access)
                .send()
                .await
                .map_err(|e| cannot_reach(NAME, &e))?;
            upload = answered(answer).await?;
            if let Some(uploaded) = Self::processed(&upload, &token)? {
                return Ok(uploaded);
            }
        }
        // Wahoo has the ride and is still working on it: accepted, not a failure.
        tracing::info!(platform = NAME, "ride accepted and still being processed");
        Ok(Uploaded {
            id: token,
            url: APP.to_owned(),
        })
    }

    /// The ride a finished `upload` became, `None` while Wahoo is still at it. `token` is the
    /// upload's own name, kept as its id when Wahoo names no workout.
    fn processed(upload: &serde_json::Value, token: &str) -> Result<Option<Uploaded>, UploadError> {
        let status = upload
            .get("status")
            .and_then(serde_json::Value::as_str)
            .unwrap_or_default();
        let id = |key: &str| {
            upload.get(key).and_then(|value| match value {
                serde_json::Value::Number(number) => Some(number.to_string()),
                serde_json::Value::String(text) if !text.is_empty() => Some(text.clone()),
                _ => None,
            })
        };
        match status {
            "complete" => {
                let workout = id("workout_id");
                let summary = id("workout_summary_id");
                let url = summary
                    .map_or_else(|| APP.to_owned(), |summary| format!("{SUMMARY}/{summary}"));
                Ok(Some(Uploaded {
                    id: workout
                        .or_else(|| id("workout_summary_id"))
                        .unwrap_or_else(|| token.to_owned()),
                    url,
                }))
            }
            // The file matches one Wahoo already has: nothing more to do.
            "duplicate" => Ok(Some(Uploaded {
                id: id("workout_id").unwrap_or_else(|| token.to_owned()),
                url: APP.to_owned(),
            })),
            "error" => {
                let why = upload
                    .get("error")
                    .and_then(serde_json::Value::as_str)
                    .map(str::trim)
                    .filter(|why| !why.is_empty())
                    .unwrap_or("Wahoo gave no reason");
                Err(UploadError::Rejected(format!(
                    "{NAME} could not process the ride: {why}."
                )))
            }
            // "pending", "in_progress", and anything Wahoo may add later.
            _ => Ok(None),
        }
    }
}

/// Keeps `tokens` in `credentials`.
fn store(credentials: &mut Credentials, tokens: &Tokens) {
    credentials.insert(ACCESS_TOKEN.to_owned(), tokens.access.clone());
    credentials.insert(REFRESH_TOKEN.to_owned(), tokens.refresh.clone());
    credentials.insert(EXPIRES_AT.to_owned(), tokens.expires_at.to_string());
}

/// The JSON of a successful answer, or what went wrong. Wahoo has no error codes of Strava's
/// kind: a 422 is a missing or invalid field or an application not approved yet, and a 429 asks
/// to wait.
async fn answered(answer: reqwest::Response) -> Result<serde_json::Value, UploadError> {
    let status = answer.status();
    let text = answer.text().await.map_err(|e| cannot_reach(NAME, &e))?;
    match status {
        StatusCode::UNAUTHORIZED => Err(UploadError::Unauthorized(format!(
            "{NAME} no longer lets RideBack in: {}.",
            describe(&text)
        ))),
        StatusCode::TOO_MANY_REQUESTS => Err(UploadError::Rejected(format!(
            "{NAME} is getting too many requests from RideBack right now: try again in a few \
             minutes."
        ))),
        StatusCode::UNPROCESSABLE_ENTITY => {
            let why = describe(&text);
            let detail = if why.is_empty() {
                String::new()
            } else {
                format!(" ({why})")
            };
            Err(UploadError::Rejected(format!(
                "{NAME} could not take the ride: one of the fields is missing or invalid, or the \
                 application is not approved yet (422){detail}."
            )))
        }
        status if status.is_success() => serde_json::from_str(&text).map_err(|e| {
            UploadError::Rejected(format!("{NAME} answered something unexpected ({e})."))
        }),
        status => Err(UploadError::Rejected(format!(
            "{NAME} refused: {} ({status}).",
            describe(&text)
        ))),
    }
}

impl ActivityUploader for Wahoo {
    fn id(&self) -> &'static str {
        "wahoo"
    }

    fn name(&self) -> &'static str {
        NAME
    }

    fn fields(&self) -> &'static [Field] {
        FIELDS
    }

    fn help(&self) -> &'static str {
        HELP
    }

    fn help_url(&self) -> &'static str {
        "https://developers.wahooligan.com"
    }

    fn redirect_uri(&self) -> Option<String> {
        Some(oauth::redirect_uri(self.port))
    }

    fn connect(
        &self,
        entered: Credentials,
        browser: Browser,
    ) -> BoxFuture<'_, Result<Account, UploadError>> {
        Box::pin(async move {
            let id = Self::application(&entered)?;
            let verifier = pkce::verifier();
            // The PKCE challenge and its method are added by `oauth::log_in_at`, which holds the
            // verifier for the token exchange; the login carries each parameter once.
            let authorize = format!(
                "{}/oauth/authorize?{}",
                self.site,
                query(&[
                    ("client_id", &id),
                    ("response_type", "code"),
                    ("scope", SCOPE),
                ])
            );
            oauth::log_in_at(
                &authorize,
                &browser,
                self.login_time,
                self.port,
                Some(&verifier),
                |grant| self.account(&id, &verifier, grant),
            )
            .await
        })
    }

    fn upload<'a>(
        &'a self,
        credentials: &'a mut Credentials,
        activity: &'a Activity,
    ) -> BoxFuture<'a, Result<Uploaded, UploadError>> {
        Box::pin(async move {
            let access = self.access_token(credentials).await?;
            self.send(&access, activity).await
        })
    }

    fn disconnect<'a>(&'a self, credentials: &'a Credentials) -> BoxFuture<'a, ()> {
        Box::pin(async move {
            // Withdrawing permissions is an API call like any other: the access token is renewed
            // first when it has expired, and a renewal is not kept (the account is going away).
            let mut renewed = credentials.clone();
            let access = match self.access_token(&mut renewed).await {
                Ok(access) => access,
                Err(_) => credentials.get(ACCESS_TOKEN).cloned().unwrap_or_default(),
            };
            if access.is_empty() {
                return;
            }
            let sent = async {
                client()?
                    .delete(format!("{}/v1/permissions", self.site))
                    .bearer_auth(&access)
                    .send()
                    .await
                    .map_err(|e| cannot_reach(NAME, &e))?
                    .error_for_status()
                    .map_err(|e| UploadError::Rejected(e.to_string()))
            }
            .await;
            if let Err(error) = sent {
                tracing::warn!(%error, platform = NAME, "cannot revoke RideBack's access");
            }
        })
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Mutex;

    use tokio::net::TcpListener;
    use tokio::sync::oneshot;

    use super::*;
    use crate::decode;
    use crate::testing::serve;

    const CONNECTED: &str = "RideBack is connected to Wahoo.";
    const FAILED: &str = "RideBack could not connect.";

    /// Wahoo at `site` on a free port, quick to poll and to give up on a login.
    fn wahoo(site: &str) -> Wahoo {
        Wahoo {
            port: 0,
            poll: Duration::ZERO,
            login_time: Duration::from_secs(5),
            ..Wahoo::with_site(site)
        }
    }

    fn application() -> Credentials {
        Credentials::from([(CLIENT_ID.to_owned(), " 123 ".to_owned())])
    }

    /// The account after a login, its access token expiring in `seconds`.
    fn connected(seconds: u64) -> Credentials {
        let mut credentials = application();
        credentials.insert(CLIENT_ID.to_owned(), "123".to_owned());
        credentials.insert(CODE_VERIFIER.to_owned(), "v1".to_owned());
        store(
            &mut credentials,
            &Tokens {
                access: "a1".to_owned(),
                refresh: "r1".to_owned(),
                expires_at: oauth::now() + seconds,
            },
        );
        credentials
    }

    /// A browser that, shown Wahoo's login, comes straight back with `answer` (a query,
    /// `STATE` standing for the state RideBack sent; `None` never comes back). Hands back the
    /// login's address and the page the browser then showed.
    fn browser(answer: Option<&'static str>) -> (Browser, oneshot::Receiver<(String, String)>) {
        let (tx, rx) = oneshot::channel();
        let tx = Mutex::new(Some(tx));
        let open = move |url: &str| {
            let url = url.to_owned();
            let parameter = |name: &str| {
                url.split(['?', '&'])
                    .find_map(|pair| pair.strip_prefix(&format!("{name}=")))
                    .map(decode)
                    .unwrap()
            };
            let (redirect, state) = (parameter("redirect_uri"), parameter("state"));
            let tx = tx.lock().unwrap().take().unwrap();
            let Some(answer) = answer else {
                drop(tx);
                return;
            };
            tokio::spawn(async move {
                let back = format!("{redirect}?{}", answer.replace("STATE", &state));
                let page = reqwest::get(back).await.unwrap().text().await.unwrap();
                let _ = tx.send((url, page));
            });
        };
        let browser = Browser {
            open: Box::new(open),
            connected_page: CONNECTED.to_owned(),
            failed_page: FAILED.to_owned(),
        };
        (browser, rx)
    }

    fn text(request: &[u8]) -> String {
        String::from_utf8_lossy(request).into_owned()
    }

    /// The form value of `name` in a request body, e.g. the code verifier of a token request.
    fn form_value(body: &str, name: &str) -> Option<String> {
        let prefix = format!("{}=", crate::encode(name));
        body.lines()
            .last()?
            .split('&')
            .find_map(|pair| pair.strip_prefix(&prefix))
            .map(decode)
    }

    fn activity() -> Activity {
        Activity {
            fit: b"FIT activity".to_vec(),
            name: "Gurten & back".to_owned(),
            external_id: "orqwa-20261012-071500".to_owned(),
            along_route: true,
        }
    }

    #[test]
    fn the_redirect_address_is_wahoos_fixed_loopback_port() {
        assert_eq!(
            Wahoo::new().redirect_uri().as_deref(),
            Some("http://127.0.0.1:47821/orqwa")
        );
        assert_eq!(Wahoo::new().redirect_uri().as_deref(), Some(REDIRECT_URI));
    }

    #[tokio::test]
    async fn connecting_logs_in_with_pkce_and_keeps_the_verifier() {
        let (site, served) = serve(vec![
            (
                "200 OK",
                r#"{"token_type":"Bearer","access_token":"a1","refresh_token":"r1",
                    "expires_in":7200,"scope":"user_read workouts_write"}"#
                    .to_owned(),
            ),
            (
                "200 OK",
                r#"{"id":60462,"first":"Bob","last":"Smith","email":"bob@example.com"}"#.to_owned(),
            ),
        ])
        .await;
        let (browser, shown) = browser(Some("code=c0de&state=STATE"));

        let account = wahoo(&site).connect(application(), browser).await.unwrap();

        assert_eq!(account.label, "Bob Smith");
        assert_eq!(account.credentials["client_id"], "123");
        assert_eq!(account.credentials["access_token"], "a1");
        assert_eq!(account.credentials["refresh_token"], "r1");
        assert!(
            !account.credentials.contains_key("client_secret"),
            "a public application keeps no secret: {:?}",
            account.credentials
        );
        let expires_at: u64 = account.credentials["expires_at"].parse().unwrap();
        assert!(
            expires_at >= oauth::now() + 7190 && expires_at <= oauth::now() + 7210,
            "two hours from now: {expires_at}"
        );
        let (login, page) = shown.await.unwrap();
        assert!(login.starts_with(&format!("{site}/oauth/authorize?client_id=123&")));
        for part in [
            "response_type=code",
            "scope=user_read%20workouts_write",
            "redirect_uri=http%3A%2F%2F127.0.0.1%3A",
            "%2Forqwa",
            "code_challenge_method=S256",
            "&state=",
        ] {
            assert!(login.contains(part), "{part} in {login}");
        }
        // Each parameter of the login once: a repeated one is a reason for a server to refuse.
        let (_, login_query) = login.split_once('?').expect("a query");
        let parameters: Vec<String> = login_query
            .split('&')
            .filter_map(|pair| pair.split_once('='))
            .map(|(name, _)| decode(name))
            .collect();
        for name in [
            "client_id",
            "response_type",
            "scope",
            "redirect_uri",
            "state",
            "code_challenge",
            "code_challenge_method",
        ] {
            assert_eq!(
                parameters
                    .iter()
                    .filter(|parameter| parameter.as_str() == name)
                    .count(),
                1,
                "{name} once in {login}"
            );
        }
        assert_eq!(parameters.len(), 7, "no other parameter in {login}");
        assert!(page.contains(CONNECTED), "{page}");
        let requests = served.await.unwrap();
        assert_eq!(
            requests.len(),
            2,
            "the code is traded, then the rider named"
        );
        let trade = text(&requests[0]);
        assert!(trade.starts_with("POST /oauth/token "));
        let body = trade.lines().last().unwrap();
        assert!(body.contains("client_id=123"), "{body}");
        assert!(body.contains("code=c0de"), "{body}");
        assert!(body.contains("grant_type=authorization_code"), "{body}");
        assert!(body.contains("code_verifier="), "{body}");
        assert!(
            body.contains("redirect_uri=http%3A%2F%2F127.0.0.1%3A"),
            "{body}"
        );
        assert!(!body.contains("client_secret"), "{body}");
        let verifier = form_value(body, "code_verifier").unwrap();
        assert!((43..=128).contains(&verifier.len()), "{verifier}");
        assert_eq!(account.credentials[CODE_VERIFIER], verifier);
        assert!(
            login.contains(&format!("code_challenge={}", pkce::challenge(&verifier))),
            "the login carries the challenge of the verifier sent with the code: {login}"
        );
        let user = text(&requests[1]);
        assert!(user.starts_with("GET /v1/user "), "{user}");
        assert!(user.contains("authorization: Bearer a1"), "{user}");
    }

    #[tokio::test]
    async fn connecting_needs_only_the_client_id() {
        let (browser, _shown) = browser(None);

        let error = wahoo("http://127.0.0.1:9")
            .connect(Credentials::new(), browser)
            .await
            .unwrap_err();

        assert!(
            matches!(&error, UploadError::Unauthorized(why) if why.contains("Client ID")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn a_login_that_names_no_rider_still_connects() {
        let (site, served) = serve(vec![
            (
                "200 OK",
                r#"{"access_token":"a1","refresh_token":"r1","expires_in":7200}"#.to_owned(),
            ),
            ("403 Forbidden", r#"{"error":"Forbidden"}"#.to_owned()),
        ])
        .await;
        let (browser, _shown) = browser(Some("code=c0de&state=STATE"));

        let account = wahoo(&site).connect(application(), browser).await.unwrap();

        assert_eq!(account.label, "Wahoo");
        assert_eq!(account.credentials["access_token"], "a1");
        assert_eq!(served.await.unwrap().len(), 2);
    }

    #[tokio::test]
    async fn a_declined_login_is_refused() {
        let (browser, _shown) = browser(Some("error=access_denied&state=STATE"));

        let error = wahoo("http://127.0.0.1:9")
            .connect(application(), browser)
            .await
            .unwrap_err();

        assert!(matches!(error, UploadError::Rejected(_)), "{error:?}");
    }

    #[tokio::test]
    async fn a_login_coming_back_for_another_request_is_refused() {
        let (browser, _shown) = browser(Some("code=c0de&state=other"));

        let error = wahoo("http://127.0.0.1:9")
            .connect(application(), browser)
            .await
            .unwrap_err();

        assert!(matches!(error, UploadError::Rejected(_)), "{error:?}");
    }

    #[tokio::test]
    async fn a_login_not_finished_in_time_gives_up() {
        let (browser, _shown) = browser(None);
        let quick = Wahoo {
            login_time: Duration::from_millis(100),
            ..wahoo("http://127.0.0.1:9")
        };

        let error = quick.connect(application(), browser).await.unwrap_err();

        assert!(matches!(error, UploadError::Rejected(_)), "{error:?}");
    }

    #[tokio::test]
    async fn a_login_on_a_busy_port_says_which_port() {
        let busy = TcpListener::bind(("127.0.0.1", PORT)).await.unwrap();
        let (browser, _shown) = browser(None);

        let error = Wahoo {
            login_time: Duration::from_secs(1),
            ..Wahoo::new()
        }
        .connect(application(), browser)
        .await
        .unwrap_err();

        drop(busy);
        assert!(
            matches!(&error, UploadError::Rejected(why) if why.contains("47821") && why.contains("in use")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn uploads_a_ride_and_links_its_workout_summary() {
        let (site, served) = serve(vec![
            (
                "201 Created",
                r#"{"id":5,"token":"tok1","status":"pending","workout_id":null,
                    "workout_summary_id":null}"#
                    .to_owned(),
            ),
            (
                "200 OK",
                r#"{"id":5,"token":"tok1","status":"in_progress"}"#.to_owned(),
            ),
            (
                "200 OK",
                r#"{"id":5,"token":"tok1","status":"complete","workout_id":42,
                    "workout_summary_id":43,"error":null}"#
                    .to_owned(),
            ),
        ])
        .await;

        let uploaded = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap();

        assert_eq!(uploaded.id, "42");
        assert_eq!(
            uploaded.url,
            "https://link.wahoofitness.com/apps/wahoo_app/workout_summaries/43"
        );
        let requests = served.await.unwrap();
        let upload = text(&requests[0]);
        assert!(
            upload.starts_with("POST /v1/workout_file_uploads "),
            "{upload}"
        );
        assert!(upload.contains("authorization: Bearer a1"), "{upload}");
        assert!(
            upload.contains("content-type: application/x-www-form-urlencoded"),
            "{upload}"
        );
        let body = upload.lines().last().unwrap();
        for (field, value) in [
            (
                "workout_file_upload[file]",
                "data:application/vnd.fit;base64,RklUIGFjdGl2aXR5",
            ),
            ("workout_file_upload[filename]", "orqwa-20261012-071500.fit"),
            ("workout_file_upload[workout_name]", "Gurten & back"),
        ] {
            assert_eq!(
                form_value(body, field).as_deref(),
                Some(value),
                "{field} in {body}"
            );
        }
        let first = text(&requests[1]);
        assert!(
            first.starts_with("GET /v1/workout_file_uploads/tok1 "),
            "{first}"
        );
        assert!(first.contains("authorization: Bearer a1"), "{first}");
        assert!(
            text(&requests[2]).starts_with("GET /v1/workout_file_uploads/tok1 "),
            "asks again until Wahoo has processed it"
        );
    }

    #[tokio::test]
    async fn an_expiring_token_is_renewed_first_with_the_verifier_and_kept() {
        let (site, served) = serve(vec![
            (
                "200 OK",
                r#"{"token_type":"Bearer","access_token":"a2","refresh_token":"r2",
                    "expires_in":7200}"#
                    .to_owned(),
            ),
            (
                "201 Created",
                r#"{"token":"tok1","status":"complete","workout_id":7,"workout_summary_id":8}"#
                    .to_owned(),
            ),
        ])
        .await;
        let mut credentials = connected(60);

        wahoo(&site)
            .upload(&mut credentials, &activity())
            .await
            .unwrap();

        assert_eq!(credentials["access_token"], "a2");
        assert_eq!(credentials["refresh_token"], "r2");
        assert_eq!(credentials[CODE_VERIFIER], "v1", "the verifier stays");
        assert_eq!(credentials["client_id"], "123");
        let expires_at: u64 = credentials["expires_at"].parse().unwrap();
        assert!(
            expires_at >= oauth::now() + 7190 && expires_at <= oauth::now() + 7210,
            "two hours from now: {expires_at}"
        );
        let requests = served.await.unwrap();
        let renewal = text(&requests[0]);
        assert!(renewal.starts_with("POST /oauth/token "));
        let body = renewal.lines().last().unwrap();
        assert!(body.contains("client_id=123"), "{body}");
        assert!(body.contains("grant_type=refresh_token"), "{body}");
        assert!(body.contains("refresh_token=r1"), "{body}");
        assert!(body.contains("code_verifier=v1"), "{body}");
        assert!(!body.contains("client_secret"), "{body}");
        assert!(text(&requests[1]).contains("authorization: Bearer a2"));
    }

    #[tokio::test]
    async fn a_ride_wahoo_is_still_processing_is_accepted_not_an_error() {
        let (site, served) = serve(vec![
            (
                "201 Created",
                r#"{"token":"tok1","status":"pending"}"#.to_owned(),
            ),
            (
                "200 OK",
                r#"{"token":"tok1","status":"pending"}"#.to_owned(),
            ),
            (
                "200 OK",
                r#"{"token":"tok1","status":"in_progress"}"#.to_owned(),
            ),
        ])
        .await;

        let uploaded = Wahoo {
            polls: 2,
            ..wahoo(&site)
        }
        .upload(&mut connected(3600), &activity())
        .await
        .unwrap();

        assert_eq!(uploaded.id, "tok1");
        assert_eq!(uploaded.url, APP);
        assert_eq!(
            served.await.unwrap().len(),
            3,
            "the upload and two questions"
        );
    }

    #[tokio::test]
    async fn a_file_wahoo_already_has_counts_as_uploaded() {
        let (site, _served) = serve(vec![(
            "201 Created",
            r#"{"token":"tok1","status":"duplicate","workout_id":null}"#.to_owned(),
        )])
        .await;

        let uploaded = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap();

        assert_eq!(uploaded.id, "tok1");
        assert_eq!(uploaded.url, APP);
    }

    #[tokio::test]
    async fn a_file_wahoo_cannot_process_says_why() {
        let (site, _served) = serve(vec![(
            "201 Created",
            r#"{"token":"tok1","status":"error","error":"The FIT file holds no activity"}"#
                .to_owned(),
        )])
        .await;

        let error = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap_err();

        assert!(
            matches!(&error, UploadError::Rejected(why) if why.contains("The FIT file holds no activity")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn too_many_requests_asks_to_try_again_later() {
        let (site, _served) = serve(vec![(
            "429 Too Many Requests",
            r#"{"error":"Too Many Requests"}"#.to_owned(),
        )])
        .await;

        let error = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap_err();

        assert!(
            matches!(&error, UploadError::Rejected(why) if why.contains("too many requests") && why.contains("try again")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn an_unprocessable_upload_names_the_reasons_and_waits_for_a_fix() {
        let (site, _served) = serve(vec![(
            "422 Unprocessable Entity",
            r#"{"error":"Unprocessable Entity"}"#.to_owned(),
        )])
        .await;

        let error = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap_err();

        assert!(
            matches!(&error, UploadError::Rejected(why) if why.contains("not approved") && why.contains("422")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn an_upload_refused_for_its_token_asks_to_connect_again() {
        let (site, _served) = serve(vec![(
            "401 Unauthorized",
            r#"{"error":"Invalid access token"}"#.to_owned(),
        )])
        .await;

        let error = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap_err();

        assert!(matches!(error, UploadError::Unauthorized(_)), "{error:?}");
    }

    #[tokio::test]
    async fn other_refusals_say_why_without_asking_to_connect_again() {
        let (site, _served) = serve(vec![(
            "500 Internal Server Error",
            r#"{"error":"Internal Server Error"}"#.to_owned(),
        )])
        .await;

        let error = wahoo(&site)
            .upload(&mut connected(3600), &activity())
            .await
            .unwrap_err();

        assert!(
            matches!(&error, UploadError::Rejected(why) if why.contains("Internal Server Error")),
            "{error:?}"
        );
    }

    #[tokio::test]
    async fn disconnecting_withdraws_the_permissions() {
        let (site, served) = serve(vec![("204 No Content", String::new())]).await;

        wahoo(&site).disconnect(&connected(3600)).await;

        let revoke = text(&served.await.unwrap()[0]);
        assert!(revoke.starts_with("DELETE /v1/permissions "), "{revoke}");
        assert!(revoke.contains("authorization: Bearer a1"), "{revoke}");
    }

    #[tokio::test]
    async fn disconnecting_after_the_token_expired_renews_it_first() {
        let (site, served) = serve(vec![
            (
                "200 OK",
                r#"{"access_token":"a2","refresh_token":"r2","expires_in":7200}"#.to_owned(),
            ),
            ("204 No Content", String::new()),
        ])
        .await;

        wahoo(&site).disconnect(&connected(60)).await;

        let requests = served.await.unwrap();
        let body = text(&requests[0]);
        assert!(body.starts_with("POST /oauth/token "), "{body}");
        assert!(body.contains("code_verifier=v1"), "{body}");
        let revoke = text(&requests[1]);
        assert!(revoke.starts_with("DELETE /v1/permissions "), "{revoke}");
        assert!(revoke.contains("authorization: Bearer a2"), "{revoke}");
    }
}
