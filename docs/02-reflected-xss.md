# Demonstration 2 - Reflected Cross-Site Scripting (CWE-79)

## 1. Objective
Investigate unsafe reflection of user input into HTML and verify the effect of context-appropriate output encoding in DVWA.

## 2. Environment
- Platform: GitHub Codespaces; Kind cluster `accuknox-lab` (Kubernetes v1.37.0).
- Namespace: `dvwa-lab`.
- Application: DVWA, Apache and PHP 8.5.12.
- Access: private port forwarding.
- Security levels: Low and Impossible.

## 3. Root cause and source analysis
The Low implementation (`vulnerabilities/xss_r/source/low.php`) reads the `name` GET parameter and concatenates it directly into an HTML greeting. It does not perform output encoding. It also sets the legacy `X-XSS-Protection` response header to `0`; modern browsers generally do not rely on this legacy filter.

The Impossible implementation (`vulnerabilities/xss_r/source/impossible.php`) applies `htmlspecialchars()` to the submitted name before including it in the HTML response. It also validates an anti-CSRF token and generates a session token for subsequent requests. Output encoding is the primary defense for the HTML text context; anti-CSRF protection addresses a separate risk.

## 4. Experimental procedure
1. Open the Reflected XSS module at Low security.
2. Submit a normal name and verify the greeting.
3. Submit harmless HTML formatting containing the text Security Lab and observe its rendering.
4. Change to Impossible and confirm the active source file.
5. Repeat the ordinary-text and formatting checks.
6. Compare the browser output and source implementations.

## 5. Observed results
| Test | Low | Impossible |
| --- | --- | --- |
| Ordinary name (Abishek) | Hello Abishek | Hello Abishek |
| Harmless bold formatting | Interpreted as HTML; text rendered bold | Formatting tags displayed literally |
| Normal greeting functionality | Preserved | Preserved |

The supplied screenshots show that the Low implementation interprets user-controlled markup, whereas the Impossible implementation renders it as text. This demonstrates HTML injection and verifies the output-encoding defense. JavaScript execution was not tested.

## 6. Evidence
Suggested repository paths (presence in the repository has not yet been verified):
- `evidence/screenshots/04-xss-baseline.png` - ordinary greeting.
- `evidence/screenshots/05-xss-low-rendering.png` - formatting interpreted.
- `evidence/screenshots/06-xss-impossible-rendering.png` - formatting displayed literally.

## 7. Potential security impact
Unsafe HTML reflection can allow unauthorized modification of page content and, under applicable browser and policy conditions, execution of untrusted script in the application's origin. These consequences may affect user trust and confidentiality. Script execution and data exposure were not demonstrated.

## 8. Recommended remediation
- Apply context-appropriate output encoding at the rendering boundary.
- Use secure templating mechanisms with automatic escaping.
- Deploy an appropriate Content Security Policy as defense in depth.
- Configure appropriate session cookie protections.

HTML text encoding alone is not a universal defense for JavaScript, CSS, URL or other rendering contexts.

## 9. Kubernetes security perspective
This module does not require a database query. The weakness originates in application response generation and browser interpretation. Kubernetes RBAC and NetworkPolicies cannot directly correct missing HTML encoding. Infrastructure isolation remains complementary.

## 10. Limitations and conclusion
Both normal-text behavior and harmless markup rendering were compared. The source and screenshots establish unsafe HTML reflection and the effectiveness of encoding for the tested HTML context. The experiment does not establish arbitrary script execution or comprehensive XSS prevention across all contexts.
