import bchase/id.{type Id, decoder_id_phantom as decoder_id, encode_id_phantom as encode_id}
import bchase/json.{decoder_timestamp, encode_timestamp, is} as j
import bchase/record.{type Archived, type Record, Archived, ArchivedAt, Record}
import gleam/dynamic/decode.{type Decoder}
import gleam/json.{type Json}
import gleam/option.{type Option, None}

pub type Crud(resource, create, update, key, context, err) {
  Crud(
    list: fn(ListReq(resource, key), context) -> Result(Paginated(resource), err),
    create: fn(CreateReq(resource, create), context) -> Result(Record(resource), err),
    update: fn(UpdateReq(resource, update), context) -> Result(Record(resource), err),
    read: fn(ReadReq(resource), context) -> Result(Record(resource), err),
    delete: fn(DeleteReq(resource), context) -> Result(Record(resource), err),
    //
    encode: fn(resource) -> Json,
  )
}

pub type Change(resource) {
  Change(
    id: Id(resource),
    action: Action,
  )
}

pub type Action {
  Created
  Updated
  Deleted
}

pub type Func(input, output) {
  Func(input: input)
}

pub type CrudReq(resource, create, update, key) {
  List(req: ListReq(resource, key))
  Create(req: CreateReq(resource, create))
  Read(req: ReadReq(resource))
  Update(req: UpdateReq(resource, update))
  Delete(req: DeleteReq(resource))
}
pub type ListReq(resource, key) {
  ListReq(params: Option(Params(key)))
}
pub type CreateReq(resource, create) {
  CreateReq(data: create)
}
pub type ReadReq(resource) {
  ReadReq(id: Id(resource))
}
pub type UpdateReq(resource, update) {
  UpdateReq(id: Id(resource), data: update)
}
pub type DeleteReq(resource) {
  DeleteReq(id: Id(resource), confirm: ConfirmDelete)
}

pub type ConfirmDelete {
  ConfirmDelete
}

pub type Params(key) {
  Params(
    // filter: Option(AndOr(Filter(key))),
    sort: List(Sort(key)),
    params: List(Param),
    pagination: Option(Pagination),
  )
}

pub type Param {
  Param(
    key: String,
    val: String,
  )
}

pub type Sort(key) {
  Sort(
    key: key,
    dir: Dir,
  )
}

pub type Dir {
  Asc
  Desc
}

pub type Pagination {
  Pagination(
    page: Int,
    limit: Int,
  )
}

pub type Paginated(t) {
  Paginated(
    resources: List(Record(t)),
    pagination: Pagination,
  )
}

pub type JsonFunction(input, output) {
  JsonFunction(
    input: j.Transcoder(input),
    output: j.Transcoder(output),
  )
}

pub fn map_output_result(
  func func: JsonFunction(input, output),
  err err: j.Transcoder(err),
) -> JsonFunction(input, Result(output, err)) {
  func |> map_output(j.result(ok: _, err:))
}

pub fn map_input(
  func func: JsonFunction(a, output),
  apply f: fn(j.Transcoder(a)) -> j.Transcoder(b),
) -> JsonFunction(b, output) {
  JsonFunction(
    input: f(func.input),
    output: func.output,
  )
}

pub fn map_output(
  func func: JsonFunction(input, a),
  apply f: fn(j.Transcoder(a)) -> j.Transcoder(b),
) -> JsonFunction(input, b) {
  JsonFunction(
    input: func.input,
    output: f(func.output),
  )
}

//

pub fn encode_param(value: Param) -> Json {
  case value {
    Param(..) as value ->
      json.object([
        #("key", json.string(value.key)),
        #("val", json.string(value.val)),
      ])
  }
}

pub fn encode_confirm_delete(value: ConfirmDelete) -> Json {
  case value {
    ConfirmDelete -> json.object([])
  }
}

pub fn decoder_archived_archived() -> Decoder(Archived) {
  use _var_constr <- decode.field("_var", is("Archived"))
  use is_archived <- decode.field("is_archived", decode.bool)
  decode.success(Archived(is_archived:))
}

pub fn decoder_archived_archived_at() -> Decoder(Archived) {
  use _var_constr <- decode.field("_var", is("ArchivedAt"))
  use time <- decode.field("time", decoder_timestamp())
  decode.success(ArchivedAt(time:))
}

pub fn encode_record(
  value: Record(resource),
  encode_resource: fn(resource) -> Json,
) -> Json {
  case value {
    Record(..) as value ->
      json.object([
        #("archived", encode_archived(value.archived)),
        #("created_at", encode_timestamp(value.created_at)),
        #("id", encode_id(value.id, encode_resource)),
        #("resource", encode_resource(value.resource)),
        #("updated_at", encode_timestamp(value.updated_at)),
      ])
  }
}

pub fn decoder_sort_sort(decoder_key: Decoder(key)) -> Decoder(Sort(key)) {
  use key <- decode.field("key", decoder_key)
  use dir <- decode.field("dir", decoder_dir())
  decode.success(Sort(key:, dir:))
}

pub fn decoder_dir_desc() -> Decoder(Dir) {
  use _var_constr <- decode.field("_var", is("Desc"))
  decode.success(Desc)
}

pub fn encode_delete_req(
  value: DeleteReq(resource),
  encode_resource: fn(resource) -> Json,
) -> Json {
  case value {
    DeleteReq(..) as value ->
      json.object([
        #("confirm", encode_confirm_delete(value.confirm)),
        #("id", encode_id(value.id, encode_resource)),
      ])
  }
}

pub fn decoder_func(
  decoder_input: Decoder(input),
  decoder_output: Decoder(output),
) -> Decoder(Func(input, output)) {
  decode.one_of(decoder_func_func(decoder_input, decoder_output), [])
}

pub fn decoder_crud_list(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  use _var_constr <- decode.field("_var", is("List"))
  use req <- decode.field(
    "req",
    decoder_list_req(decoder_resource, decoder_key),
  )
  decode.success(List(req:))
}

pub fn encode_crud(
  value: CrudReq(resource, create, update, key),
  encode_resource: fn(resource) -> Json,
  encode_create: fn(create) -> Json,
  encode_update: fn(update) -> Json,
  encode_key: fn(key) -> Json,
) -> Json {
  case value {
    List(..) as value ->
      json.object([
        #("_var", json.string("List")),
        #("req", encode_list_req(value.req, encode_resource, encode_key)),
      ])
    Create(..) as value ->
      json.object([
        #("_var", json.string("Create")),
        #("req", encode_create_req(value.req, encode_resource, encode_create)),
      ])
    Read(..) as value ->
      json.object([
        #("_var", json.string("Read")),
        #("req", encode_read_req(value.req, encode_resource)),
      ])
    Update(..) as value ->
      json.object([
        #("_var", json.string("Update")),
        #("req", encode_update_req(value.req, encode_resource, encode_update)),
      ])
    Delete(..) as value ->
      json.object([
        #("_var", json.string("Delete")),
        #("req", encode_delete_req(value.req, encode_resource)),
      ])
  }
}

pub fn decoder_crud(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  decode.one_of(
    decoder_crud_list(
      decoder_resource,
      decoder_create,
      decoder_update,
      decoder_key,
    ),
    [
      decoder_crud_create(
        decoder_resource,
        decoder_create,
        decoder_update,
        decoder_key,
      ),
      decoder_crud_read(
        decoder_resource,
        decoder_create,
        decoder_update,
        decoder_key,
      ),
      decoder_crud_update(
        decoder_resource,
        decoder_create,
        decoder_update,
        decoder_key,
      ),
      decoder_crud_delete(
        decoder_resource,
        decoder_create,
        decoder_update,
        decoder_key,
      ),
    ],
  )
}

pub fn encode_pagination(value: Pagination) -> Json {
  case value {
    Pagination(..) as value ->
      json.object([
        #("limit", json.int(value.limit)),
        #("page", json.int(value.page)),
      ])
  }
}

pub fn decoder_crud_create(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  use _var_constr <- decode.field("_var", is("Create"))
  use req <- decode.field(
    "req",
    decoder_create_req(decoder_resource, decoder_create),
  )
  decode.success(Create(req:))
}

pub fn decoder_create_req_create_req(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
) -> Decoder(CreateReq(resource, create)) {
  use data <- decode.field("data", decoder_create)
  decode.success(CreateReq(data:))
}

pub fn decoder_action_deleted() -> Decoder(Action) {
  use _var_constr <- decode.field("_var", is("Deleted"))
  decode.success(Deleted)
}

pub fn decoder_dir() -> Decoder(Dir) {
  decode.one_of(decoder_dir_asc(), [decoder_dir_desc()])
}

pub fn decoder_action() -> Decoder(Action) {
  decode.one_of(decoder_action_created(), [
    decoder_action_updated(),
    decoder_action_deleted(),
  ])
}

pub fn decoder_list_req_list_req(
  decoder_resource: Decoder(resource),
  decoder_key: Decoder(key),
) -> Decoder(ListReq(resource, key)) {
  use params <- decode.optional_field(
    "params",
    None,
    decode.optional(decoder_params(decoder_key)),
  )
  decode.success(ListReq(params:))
}

pub fn encode_update_req(
  value: UpdateReq(resource, update),
  encode_resource: fn(resource) -> Json,
  encode_update: fn(update) -> Json,
) -> Json {
  case value {
    UpdateReq(..) as value ->
      json.object([
        #("data", encode_update(value.data)),
        #("id", encode_id(value.id, encode_resource)),
      ])
  }
}

pub fn decoder_pagination_pagination() -> Decoder(Pagination) {
  use page <- decode.field("page", decode.int)
  use limit <- decode.field("limit", decode.int)
  decode.success(Pagination(page:, limit:))
}

pub fn decoder_sort(decoder_key: Decoder(key)) -> Decoder(Sort(key)) {
  decode.one_of(decoder_sort_sort(decoder_key), [])
}

pub fn decoder_action_updated() -> Decoder(Action) {
  use _var_constr <- decode.field("_var", is("Updated"))
  decode.success(Updated)
}

pub fn decoder_confirm_delete_confirm_delete() -> Decoder(ConfirmDelete) {
  decode.success(ConfirmDelete)
}

pub fn decoder_create_req(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
) -> Decoder(CreateReq(resource, create)) {
  decode.one_of(
    decoder_create_req_create_req(decoder_resource, decoder_create),
    [],
  )
}

pub fn encode_func(
  value: Func(input, output),
  encode_input: fn(input) -> Json,
  encode_output: fn(output) -> Json,
) -> Json {
  case value {
    Func(..) as value -> json.object([#("input", encode_input(value.input))])
  }
}

pub fn decoder_param_param() -> Decoder(Param) {
  use key <- decode.field("key", decode.string)
  use val <- decode.field("val", decode.string)
  decode.success(Param(key:, val:))
}

pub fn encode_dir(value: Dir) -> Json {
  case value {
    Asc -> json.object([#("_var", json.string("Asc"))])
    Desc -> json.object([#("_var", json.string("Desc"))])
  }
}

pub fn decoder_params_params(
  decoder_key: Decoder(key),
) -> Decoder(Params(key)) {
  use sort <- decode.field("sort", decode.list(decoder_sort(decoder_key)))
  use params <- decode.field("params", decode.list(decoder_param()))
  use pagination <- decode.optional_field(
    "pagination",
    None,
    decode.optional(decoder_pagination()),
  )
  decode.success(Params(sort:, params:, pagination:))
}

pub fn encode_create_req(
  value: CreateReq(resource, create),
  encode_resource: fn(resource) -> Json,
  encode_create: fn(create) -> Json,
) -> Json {
  case value {
    CreateReq(..) as value ->
      json.object([#("data", encode_create(value.data))])
  }
}

pub fn decoder_update_req_update_req(
  decoder_resource: Decoder(resource),
  decoder_update: Decoder(update),
) -> Decoder(UpdateReq(resource, update)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  use data <- decode.field("data", decoder_update)
  decode.success(UpdateReq(id:, data:))
}

pub fn decoder_param() -> Decoder(Param) {
  decode.one_of(decoder_param_param(), [])
}

pub fn decoder_record(
  decoder_resource: Decoder(resource),
) -> Decoder(Record(resource)) {
  decode.one_of(decoder_record_record(decoder_resource), [])
}

pub fn decoder_params(decoder_key: Decoder(key)) -> Decoder(Params(key)) {
  decode.one_of(decoder_params_params(decoder_key), [])
}

pub fn decoder_pagination() -> Decoder(Pagination) {
  decode.one_of(decoder_pagination_pagination(), [])
}

pub fn decoder_archived() -> Decoder(Archived) {
  decode.one_of(decoder_archived_archived(), [decoder_archived_archived_at()])
}

pub fn encode_read_req(
  value: ReadReq(resource),
  encode_resource: fn(resource) -> Json,
) -> Json {
  case value {
    ReadReq(..) as value ->
      json.object([#("id", encode_id(value.id, encode_resource))])
  }
}

pub fn decoder_read_req_read_req(
  decoder_resource: Decoder(resource),
) -> Decoder(ReadReq(resource)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  decode.success(ReadReq(id:))
}

pub fn decoder_delete_req_delete_req(
  decoder_resource: Decoder(resource),
) -> Decoder(DeleteReq(resource)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  use confirm <- decode.field("confirm", decoder_confirm_delete())
  decode.success(DeleteReq(id:, confirm:))
}

pub fn decoder_action_created() -> Decoder(Action) {
  use _var_constr <- decode.field("_var", is("Created"))
  decode.success(Created)
}

pub fn encode_list_req(
  value: ListReq(resource, key),
  encode_resource: fn(resource) -> Json,
  encode_key: fn(key) -> Json,
) -> Json {
  case value {
    ListReq(..) as value ->
      json.object([
        #("params", json.nullable(value.params, encode_params(_, encode_key))),
      ])
  }
}

pub fn encode_action(value: Action) -> Json {
  case value {
    Created -> json.object([#("_var", json.string("Created"))])
    Updated -> json.object([#("_var", json.string("Updated"))])
    Deleted -> json.object([#("_var", json.string("Deleted"))])
  }
}

pub fn decoder_list_req(
  decoder_resource: Decoder(resource),
  decoder_key: Decoder(key),
) -> Decoder(ListReq(resource, key)) {
  decode.one_of(decoder_list_req_list_req(decoder_resource, decoder_key), [])
}

pub fn decoder_confirm_delete() -> Decoder(ConfirmDelete) {
  decode.one_of(decoder_confirm_delete_confirm_delete(), [])
}

pub fn decoder_dir_asc() -> Decoder(Dir) {
  use _var_constr <- decode.field("_var", is("Asc"))
  decode.success(Asc)
}

pub fn encode_sort(value: Sort(key), encode_key: fn(key) -> Json) -> Json {
  case value {
    Sort(..) as value ->
      json.object([
        #("dir", encode_dir(value.dir)),
        #("key", encode_key(value.key)),
      ])
  }
}

pub fn decoder_crud_delete(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  use _var_constr <- decode.field("_var", is("Delete"))
  use req <- decode.field("req", decoder_delete_req(decoder_resource))
  decode.success(Delete(req:))
}

pub fn decoder_delete_req(
  decoder_resource: Decoder(resource),
) -> Decoder(DeleteReq(resource)) {
  decode.one_of(decoder_delete_req_delete_req(decoder_resource), [])
}

pub fn decoder_crud_update(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  use _var_constr <- decode.field("_var", is("Update"))
  use req <- decode.field(
    "req",
    decoder_update_req(decoder_resource, decoder_update),
  )
  decode.success(Update(req:))
}

pub fn decoder_update_req(
  decoder_resource: Decoder(resource),
  decoder_update: Decoder(update),
) -> Decoder(UpdateReq(resource, update)) {
  decode.one_of(
    decoder_update_req_update_req(decoder_resource, decoder_update),
    [],
  )
}

pub fn decoder_record_record(
  decoder_resource: Decoder(resource),
) -> Decoder(Record(resource)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  use created_at <- decode.field("created_at", decoder_timestamp())
  use updated_at <- decode.field("updated_at", decoder_timestamp())
  use archived <- decode.field("archived", decoder_archived())
  use resource <- decode.field("resource", decoder_resource)
  decode.success(Record(id:, created_at:, updated_at:, archived:, resource:))
}

pub fn decoder_crud_read(
  decoder_resource: Decoder(resource),
  decoder_create: Decoder(create),
  decoder_update: Decoder(update),
  decoder_key: Decoder(key),
) -> Decoder(CrudReq(resource, create, update, key)) {
  use _var_constr <- decode.field("_var", is("Read"))
  use req <- decode.field("req", decoder_read_req(decoder_resource))
  decode.success(Read(req:))
}

pub fn decoder_read_req(
  decoder_resource: Decoder(resource),
) -> Decoder(ReadReq(resource)) {
  decode.one_of(decoder_read_req_read_req(decoder_resource), [])
}

pub fn decoder_func_func(
  decoder_input: Decoder(input),
  decoder_output: Decoder(output),
) -> Decoder(Func(input, output)) {
  use input <- decode.field("input", decoder_input)
  decode.success(Func(input:))
}

pub fn encode_params(value: Params(key), encode_key: fn(key) -> Json) -> Json {
  case value {
    Params(..) as value ->
      json.object([
        #("pagination", json.nullable(value.pagination, encode_pagination)),
        #("params", json.array(value.params, encode_param)),
        #("sort", json.array(value.sort, encode_sort(_, encode_key))),
      ])
  }
}

pub fn encode_archived(value: Archived) -> Json {
  case value {
    Archived(..) as value ->
      json.object([
        #("_var", json.string("Archived")),
        #("is_archived", json.bool(value.is_archived)),
      ])
    ArchivedAt(..) as value ->
      json.object([
        #("_var", json.string("ArchivedAt")),
        #("time", encode_timestamp(value.time)),
      ])
  }
}

pub fn decoder_change(
  decoder_resource: Decoder(resource),
) -> Decoder(Change(resource)) {
  decode.one_of(decoder_change_change(decoder_resource), [])
}

pub fn decoder_change_change(
  decoder_resource: Decoder(resource),
) -> Decoder(Change(resource)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  use action <- decode.field("action", decoder_action())
  decode.success(Change(id:, action:))
}

pub fn encode_change(
  value: Change(resource),
  encode_resource: fn(resource) -> Json,
) -> Json {
  case value {
    Change(..) as value ->
      json.object([
        #("action", encode_action(value.action)),
        #("id", encode_id(value.id, encode_resource)),
      ])
  }
}

pub fn decoder_paginated(decoder_t: Decoder(t)) -> Decoder(Paginated(t)) {
  decode.one_of(decoder_paginated_paginated(decoder_t), [])
}

pub fn decoder_paginated_paginated(
  decoder_t: Decoder(t),
) -> Decoder(Paginated(t)) {
  use resources <- decode.field(
    "resources",
    decode.list(decoder_record(decoder_t)),
  )
  use pagination <- decode.field("pagination", decoder_pagination())
  decode.success(Paginated(resources:, pagination:))
}

pub fn encode_paginated(value: Paginated(t), encode_t: fn(t) -> Json) -> Json {
  case value {
    Paginated(..) as value ->
      json.object([
        #("pagination", encode_pagination(value.pagination)),
        #("resources", json.array(value.resources, encode_record(_, encode_t))),
      ])
  }
}
