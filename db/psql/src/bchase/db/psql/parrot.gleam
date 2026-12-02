import bchase/monad/read_write_result.{pure, do} as monad
import bchase/lens
import gleam/dynamic/decode.{type Decoder}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import parrot/dev as parrot
import pog

pub type Parrot(t) =
  #(String, List(parrot.Param), Decoder(t))

pub fn map(
  parrot x: #(String, List(parrot.Param), Decoder(a)),
  apply f: fn(a) -> b,
) -> #(String, List(parrot.Param), Decoder(b)) {
  #(x.0, x.1, x.2 |> decode.map(f))
}

pub fn execute(
  query query: Parrot(row),
  conn conn: pog.Connection,
  err err: fn(pog.QueryError) -> err,
  rows rows: fn(List(row)) -> Result(t, err),
) -> Result(t, err) {
  query.0
  |> pog.query
  |> pog.returning(query.2)
  |> list.fold(query.1, _, fn(acc, param) {
    param
    |> to_pog
    |> pog.parameter(acc, _)
  })
  |> pog.execute(conn)
  |> result.map_error(err)
  |> result.try(fn(x) { rows(x.rows) })
}

pub fn many(
  query query: Parrot(t),
  conn conn: pog.Connection,
  err err: fn(pog.QueryError) -> err,
) -> Result(List(t), err) {
  execute(query:, conn:, err:, rows: Ok)
}

pub fn exec(
  query query: Parrot(t),
  conn conn: pog.Connection,
  err err: fn(pog.QueryError) -> err,
) -> Result(Nil, err) {
  execute(query:, conn:, err:, rows: fn(_rows) { Ok(Nil) })
}

pub fn one_maybe(
  query query: Parrot(t),
  conn conn: pog.Connection,
  err err: fn(pog.QueryError) -> err,
) -> Result(Option(t), err) {
  execute(query:, conn:, err:, rows: fn(rows) {
    case rows {
      [row, ..] -> Ok(Some(row))
      [] -> Ok(None)
    }
  })
}

pub fn one_or(
  query query: Parrot(t),
  conn conn: pog.Connection,
  default default: t,
  err err: fn(pog.QueryError) -> err,
) -> Result(t, err) {
  execute(query:, conn:, err:, rows: fn(rows) {
    case rows {
      [row, ..] -> Ok(row)
      [] -> Ok(default)
    }
  })
}

pub fn one(
  query query: Parrot(t),
  conn conn: pog.Connection,
  not_found_err not_found_err: err,
  err err: fn(pog.QueryError) -> err,
) -> Result(t, err) {
  execute(query:, conn:, err:, rows: fn(rows) {
    case rows {
      [row, ..] -> Ok(row)
      [] -> Error(not_found_err)
    }
  })
}

//

pub type DB(t, err, ctx, conn, write) =
  monad.ReadWriteResult(t, err, ContextDb(ctx, conn), write)

pub opaque type ContextDb(ctx, conn) {
  ContextDb(
    context: ctx,
    conn: conn,
  )
}

pub type Err(err) {
  QueryError(pog.QueryError)
  TransactionError(pog.TransactionError(err))
}

pub fn execute_m(
  query query: Parrot(row),
  err to_err: fn(Err(err)) -> err,
  f f: fn(Parrot(row), pog.Connection, fn(pog.QueryError) -> err) -> Result(t, err),
) -> DB(t, err, ctx, pog.Connection, write) {
  use conn <- do(conn())
  let err = fn(err) { to_err(QueryError(err)) }

  query
  |> f(conn, err)
  |> monad.from_result
}

pub fn many_m(
  query query: Parrot(t),
  err err: fn(Err(err)) -> err,
) -> DB(List(t), err, ctx, pog.Connection, write) {
  execute_m(query:, err:, f: many)
}

pub fn one_maybe_m(
  query query: Parrot(t),
  err err: fn(Err(err)) -> err,
) -> DB(Option(t), err, ctx, pog.Connection, write) {
  execute_m(query:, err:, f: one_maybe)
}

pub fn one_or_m(
  query query: Parrot(t),
  default default: t,
  err err: fn(Err(err)) -> err,
) -> DB(t, err, ctx, pog.Connection, write) {
  execute_m(query:, err:, f: fn(query, conn, err) {
    one_or(query:, conn:, default:, err:)
  })
}

pub fn one_m(
  query query: Parrot(t),
  not_found_err not_found_err: err,
  err err: fn(Err(err)) -> err,
) -> DB(t, err, ctx, pog.Connection, write) {
  execute_m(query:, err:, f: fn(query, conn, err) {
    one(query:, conn:, not_found_err:, err:)
  })
}

pub fn db(
  db db: DB(t, err, ctx, pog.Connection, write),
  conn get_conn: fn(ctx) -> pog.Connection,
  write write: write,
) -> monad.ReadWriteResult(t, err, ctx, write) {
  use ctx <- monad.read(lens.identity)

  monad.run(db, ContextDb(ctx, get_conn(ctx)), write)
  |> monad.from_result
}

pub fn transaction(
  db db: DB(t, err, ctx, pog.Connection, write),
  conn get_conn: fn(ctx) -> pog.Connection,
  write write: write,
  err err: fn(pog.TransactionError(err)) -> err,
) -> monad.ReadWriteResult(t, err, ctx, write) {
  use ctx <- monad.read(lens.identity)

  pog.transaction(get_conn(ctx), fn(conn) {
    monad.run(db, ContextDb(ctx, conn), write)
  })
  |> result.map_error(err)
  |> monad.from_result
}

//

fn conn() -> DB(pog.Connection, err, ctx, pog.Connection, write) {
  use ctx: ContextDb(ctx, pog.Connection) <- monad.read_()
  pure(ctx.conn)
}

//

fn to_pog(param: parrot.Param) -> pog.Value {
  case param {
    parrot.ParamBool(x) -> pog.bool(x)
    parrot.ParamFloat(x) -> pog.float(x)
    parrot.ParamInt(x) -> pog.int(x)
    parrot.ParamString(x) -> pog.text(x)
    parrot.ParamBitArray(x) -> pog.bytea(x)
    parrot.ParamList(x) -> pog.array(to_pog, x)
    parrot.ParamNullable(x) -> pog.nullable(to_pog, x)
    parrot.ParamDate(x) -> pog.calendar_date(x)
    parrot.ParamTimestamp(x) -> pog.timestamp(x)
    parrot.ParamDynamic(_) -> panic as "cannot process dynamic parameter"
  }
}
