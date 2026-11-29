import bchase/record.{type Record}
import bchase/api/generic.{type Func, List, Create, Read, Update, Delete, type CrudReq, type Crud, type Paginated}
import bchase/json as j
import bchase/monad/read_write_result as monad
import gleam/pair
import gleam/json.{type Json}
import bchase/http/status.{type Status}

type App(t, err, ctx, write) = monad.ReadWriteResult(t, err, ctx, write)

pub fn process_func(
  func func: Func(input, output),
  status status: Status,
  handler process: fn(input) -> App(output, err, ctx, write),
  encode encode: fn(output) -> Json,
  //
  ctx ctx: ctx,
  run run: fn(App(output, err, ctx, write), ctx) -> Result(output, err),
  to_api_err to_api_err: fn(err) -> #(Status, api_err),
  encode_api_err encode_api_err: fn(api_err) -> Json,
) -> #(Status, Json) {
  let result = run(process(func.input), ctx)

  let #(status, result) =
    case result {
      Ok(return) ->
        #(status, Ok(return))

      Error(err) ->
        err
        |> to_api_err
        |> pair.map_second(Error)
    }

  #(status, j.encode_result(
    result:,
    ok: encode,
    err: encode_api_err,
  ))
}

pub type CrudConfig(err, api_err) {
  CrudConfig(
    to_api_err: fn(err) -> #(Status, api_err),
    encode_api_err: fn(api_err) -> Json,
    statuses: CrudSuccessStatuses,
  )
}

pub type CrudSuccessStatuses {
  CrudSuccessStatuses(
    list: Status,
    create: Status,
    read: Status,
    update: Status,
    delete: Status,
  )
}

pub fn process_crud(
  req req: CrudReq(resource, create, update, key),
  ctx ctx: ctx,
  handler handler: Crud(resource, create, update, key, ctx, err),
  crud crud: CrudConfig(err, api_err),
) -> #(Status, Json) {
  case req {
    List(req:) ->
      encode_paginated(handler.list(req, ctx), handler.encode, crud.statuses.list, crud)

    Create(req:) ->
      encode_record(handler.create(req, ctx), handler.encode, crud.statuses.create, crud)

    Read(req:) ->
      encode_record(handler.read(req, ctx), handler.encode, crud.statuses.read, crud)

    Update(req:) ->
      encode_record(handler.update(req, ctx), handler.encode, crud.statuses.update, crud)

    Delete(req:) ->
      encode_record(handler.delete(req, ctx), handler.encode, crud.statuses.delete, crud)
  }
}

fn encode_record(
  result: Result(Record(t), err),
  encode: fn(t) -> Json,
  status: Status,
  crud: CrudConfig(err, api_err),
) -> #(Status, Json) {
  case result {
    Ok(resource) ->
      #(status, generic.encode_record(resource, encode))

    Error(err) ->
      err
      |> crud.to_api_err
      |> pair.map_second(crud.encode_api_err)
  }
}

fn encode_paginated(
  result: Result(Paginated(t), err),
  encode: fn(t) -> Json,
  status: Status,
  crud: CrudConfig(err, api_err),
) -> #(Status, Json) {
  case result {
    Ok(resources) ->
      #(status, generic.encode_paginated(resources, encode))

    Error(err) ->
      err
      |> crud.to_api_err
      |> pair.map_second(crud.encode_api_err)
  }
}
