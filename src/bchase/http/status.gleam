pub type Status {
  // 2XX
  OK
  Created
  // 4XX
  BadRequest
  Unauthorized
  NotFound
  UnprocessableContent
  // 5XX
  InternalServerError
}

pub fn to_int(
  status status: Status,
) -> Int {
  case status {
    OK -> 200
    Created -> 201
    BadRequest -> 400
    Unauthorized -> 401
    NotFound -> 404
    UnprocessableContent -> 422
    InternalServerError -> 500
  }
}
