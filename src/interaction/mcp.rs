//! Local stdio MCP adapter over the existing CLI tool dispatch.
use super::cli;
use crate::{Application, contracts::AppResult};
use serde_json::{Value, json};
use std::{
    collections::HashMap,
    io::{self, BufRead, Read, Write},
};

const VERSION: &str = "2025-11-25";
const MAX_MESSAGE: u64 = 1024 * 1024;

#[derive(Default)]
struct Session {
    initialized: bool,
    ready: bool,
    maintenance: bool,
}

fn definitions(maintenance: bool) -> Vec<Value> {
    cli::catalog()["tools"]
        .as_array()
        .expect("catalog tools")
        .iter()
        .filter(|tool| maintenance || tool["confirmation_required"] != true)
        .map(|tool| {
            let destructive = tool["confirmation_required"] == true;
            let mut schema = tool["input_schema"].clone();
            if destructive {
                schema["properties"]["confirmed"] = json!({"type":"boolean","const":true});
                schema["required"]
                    .as_array_mut()
                    .expect("required")
                    .push(json!("confirmed"));
            }
            json!({"name":tool["name"],"description":tool["description"],"inputSchema":schema,
                "annotations":{"readOnlyHint":!destructive,"destructiveHint":destructive,
                "openWorldHint":false}})
        })
        .collect()
}

fn invoke(params: &Value, maintenance: bool) -> Result<Value, (i64, String)> {
    let invalid = |message: &str| (-32602, message.to_owned());
    let name = params["name"]
        .as_str()
        .ok_or_else(|| invalid("Missing tool name"))?;
    let tools = definitions(maintenance);
    let tool = tools
        .iter()
        .find(|t| t["name"] == name)
        .ok_or_else(|| invalid("Tool unavailable in this session"))?;
    let empty = json!({});
    let arguments = params
        .get("arguments")
        .unwrap_or(&empty)
        .as_object()
        .ok_or_else(|| invalid("arguments must be an object"))?;
    let schema = &tool["inputSchema"];
    for required in schema["required"].as_array().expect("required") {
        if !arguments.contains_key(required.as_str().expect("key")) {
            return Err(invalid("Missing required argument"));
        }
    }
    let properties = schema["properties"].as_object().expect("properties");
    let mut options = HashMap::from([
        ("--tool".to_owned(), name.to_owned()),
        ("--no-record".to_owned(), "true".to_owned()),
    ]);
    for (key, value) in arguments {
        let property = properties
            .get(key)
            .ok_or_else(|| invalid("Unknown argument"))?;
        let text = match property["type"].as_str() {
            Some("string") => {
                let text = value
                    .as_str()
                    .filter(|s| !s.is_empty())
                    .ok_or_else(|| invalid("Expected nonempty string"))?;
                text.to_owned()
            }
            Some("integer") => {
                let pid = value
                    .as_u64()
                    .filter(|n| *n > 0 && *n <= u32::MAX as u64)
                    .ok_or_else(|| invalid("Invalid PID"))?;
                pid.to_string()
            }
            Some("boolean") if value == true => "true".into(),
            _ => return Err(invalid("Invalid argument type or confirmation")),
        };
        let option = match key.as_str() {
            "confirmed" => "--confirm",
            "created_at" => "--created-at",
            "request_file" => "--request-file",
            "run_dir" => "--run-dir",
            "pid" => "--pid",
            _ => return Err(invalid("Unsupported argument")),
        };
        options.insert(option.into(), text);
    }
    // Reuse business dispatch, including process identities, protections and confirmation.
    let result = cli::run_tool(&options, &Application::default());
    match result {
        Ok(report) => {
            let failed = report.completion != "success";
            let value = serde_json::to_value(report).map_err(|e| (-32603, e.to_string()))?;
            Ok(json!({"content":[{"type":"text","text":value.to_string()}],
                "structuredContent":value,"isError":failed}))
        }
        Err(message) => Ok(json!({"content":[{"type":"text","text":message}],"isError":true})),
    }
}

impl Session {
    fn dispatch(&mut self, message: Value) -> Option<Value> {
        let id = message.get("id").cloned();
        let method = message["method"].as_str();
        if message["jsonrpc"] != "2.0"
            || method.is_none()
            || id
                .as_ref()
                .is_some_and(|i| !i.is_string() && !i.is_number())
        {
            return Some(json!({"jsonrpc":"2.0","id":null,
                "error":{"code":-32600,"message":"Invalid request"}}));
        }
        let method = method.expect("method checked");
        if id.is_none() {
            if method == "notifications/initialized" && self.initialized {
                self.ready = true;
            }
            return None;
        }
        let params = &message["params"];
        let result = match method {
            "initialize" if !self.initialized => {
                if !params["protocolVersion"].is_string()
                    || !params["clientInfo"].is_object()
                    || !params["capabilities"].is_object()
                {
                    Err((-32602, "Invalid initialize parameters".into()))
                } else {
                    self.initialized = true;
                    let requested = params["protocolVersion"].as_str().expect("version");
                    let version = match requested {
                        "2024-11-05" | "2025-03-26" | "2025-06-18" => requested,
                        _ => VERSION,
                    };
                    Ok(
                        json!({"protocolVersion":version,"capabilities":{"tools":{}},
                        "serverInfo":{"name":"cpu-memory-cleanup","version":crate::VERSION},
                        "instructions":"Read-only by default. Maintenance requires server opt-in and explicit per-call confirmation. Calls are serial; close stdin to stop."}),
                    )
                }
            }
            "ping" => Ok(json!({})),
            _ if !self.ready => Err((-32000, "Session not ready".into())),
            "tools/list" => Ok(json!({"tools":definitions(self.maintenance)})),
            "tools/call" => invoke(params, self.maintenance),
            _ => Err((-32601, "Method not found".into())),
        };
        Some(match result {
            Ok(value) => json!({"jsonrpc":"2.0","id":id,"result":value}),
            Err((code, message)) => {
                json!({"jsonrpc":"2.0","id":id,"error":{"code":code,"message":message}})
            }
        })
    }
}

pub fn serve(maintenance: bool) -> AppResult<i32> {
    let mut session = Session {
        maintenance,
        ..Session::default()
    };
    let stdin = io::stdin();
    let mut input = stdin.lock();
    let stdout = io::stdout();
    let mut output = stdout.lock();
    loop {
        let mut bytes = Vec::new();
        let length = input
            .by_ref()
            .take(MAX_MESSAGE + 1)
            .read_until(b'\n', &mut bytes)
            .map_err(|e| e.to_string())?;
        if length == 0 {
            return Ok(0);
        }
        if bytes.len() as u64 > MAX_MESSAGE {
            return Err("MCP message exceeds 1 MiB".into());
        }
        let response = match serde_json::from_slice(&bytes) {
            Ok(message) => session.dispatch(message),
            Err(_) => Some(
                json!({"jsonrpc":"2.0","id":null,"error":{"code":-32700,"message":"Parse error"}}),
            ),
        };
        if let Some(response) = response {
            writeln!(output, "{response}").map_err(|e| e.to_string())?;
            output.flush().map_err(|e| e.to_string())?;
        }
    }
}
