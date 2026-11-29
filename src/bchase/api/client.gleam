import bchase/function.{x}
import bchase/json as j
import gleam/json.{type Json}
import gleam/dynamic/decode.{type Decoder}
import lustre/effect.{type Effect}

pub type Req(api, input, output) {
  Req(
    wrap: fn(input) -> api,
    decoder: Decoder(output),
  )
}

pub type Resp(t, api_err, client_err) = Result(t, RespErr(api_err, client_err))

pub type RespErr(api_err, client_err) {
  ClientErr(client_err)
  ApiErr(api_err)
}

pub fn post(
  req req: Req(api, input, output),
  input input: input,
  msg msg: fn(Resp(output, api_err, client_err)) -> msg,
  //
  path path: String,
  encode encode: fn(api) -> Json,
  decoder_api_err decoder_api_err: Decoder(api_err),
  //
  send send: fn(String, Json, Decoder(Result(output, api_err))) -> Effect(Result(Result(output, api_err), client_err)),
) -> Effect(msg) {
  send(
    path,
    encode(req.wrap(input)),
    j.decoder_result(req.decoder, decoder_api_err),
  )
  |> effect.map(x(msg, to_resp))
}

fn to_resp(
 result result: Result(Result(t, api_err), client_err)
) -> Resp(t, api_err, client_err) {
  case result {
    Ok(Ok(x)) -> Ok(x)
    Ok(Error(err)) -> Error(ApiErr(err))
    Error(err) -> Error(ClientErr(err))
  }
}
