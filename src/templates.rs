use minijinja::Environment;
use serde::Serialize;

/// Renders a template loaded at runtime from `site_code.templates`.
pub fn render<S: Serialize>(
    templates: &[(String, String)],
    name: &str,
    ctx: S,
) -> Result<String, String> {
    let mut env = Environment::new();
    for (tmpl_name, body) in templates {
        env.add_template(tmpl_name, body)
            .map_err(|err| format!("template '{tmpl_name}' parse error: {err}"))?;
    }

    let tmpl = env
        .get_template(name)
        .map_err(|err| format!("template '{name}' not found: {err}"))?;

    tmpl.render(ctx)
        .map_err(|err| format!("template '{name}' render error: {err}"))
}
