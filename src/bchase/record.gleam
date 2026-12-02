import gleam/option.{type Option, Some, None}
import bchase/json.{decoder_timestamp, encode_timestamp} as _
import bchase/id.{type Id, decoder_id_phantom as decoder_id, encode_id_phantom as encode_id}
import bchase/json.{is} as _
import gleam/dynamic/decode.{type Decoder}
import gleam/json.{type Json}
import gleam/time/timestamp.{type Timestamp}

pub type Record(resource) {
  Record(
    id: Id(resource),
    created_at: Timestamp,
    updated_at: Timestamp,
    archived: Archived,
    resource: resource,
  )
}

pub type Archived {
  Archived(is_archived: Bool)
  ArchivedAt(time: Timestamp)
}

pub fn is_archived(
  record record: Record(t),
) -> Bool {
  case record.archived {
    Archived(is_archived:) -> is_archived
    ArchivedAt(..) -> True
  }
}

pub fn to_archived(
  archived is_archived: Bool,
) -> Archived {
  Archived(is_archived:)
}

pub fn to_archived_at(
  archived_at archived_at: Option(Timestamp),
) -> Archived {
  case archived_at {
    Some(t) -> ArchivedAt(t)
    None -> Archived(False)
  }
}

//

pub fn decoder_archived() -> Decoder(Archived) {
  decode.one_of(decoder_archived_archived(), [decoder_archived_archived_at()])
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

pub fn decoder_record(
  decoder_resource: Decoder(resource),
) -> Decoder(Record(resource)) {
  use id <- decode.field("id", decoder_id(decoder_resource))
  use created_at <- decode.field("created_at", decoder_timestamp())
  use updated_at <- decode.field("updated_at", decoder_timestamp())
  use archived <- decode.field("archived", decoder_archived())
  use resource <- decode.field("resource", decoder_resource)
  decode.success(Record(id:, created_at:, updated_at:, archived:, resource:))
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

pub fn encode_record(
  value: Record(resource),
  encode_resource: fn(resource) -> Json,
) -> Json {
  json.object([
    #("archived", encode_archived(value.archived)),
    #("created_at", encode_timestamp(value.created_at)),
    #("id", encode_id(value.id, encode_resource)),
    #("resource", encode_resource(value.resource)),
    #("updated_at", encode_timestamp(value.updated_at)),
  ])
}
