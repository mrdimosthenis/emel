import emel/lazy/math/geometry
import emel/lazy/math/statistics
import emel/utils/zlist as ut_zlist
import gleam_zlists.{type ZList} as zlist

fn updated_weights(
  ws: ZList(Float),
  xs: ZList(ZList(Float)),
  ys: ZList(Float),
  a: Float,
) -> ZList(Float) {
  zlist.reduce(zlist.zip(xs, ys), ws, fn(p, acc) {
    let #(x, y) = p
    let pairs =
      zlist.zip(acc, x)
      |> zlist.realize
    let y_hat =
      pairs
      |> zlist.map(fn(t) {
        let #(wi, xi) = t
        wi *. xi
      })
      |> zlist.sum
    let common_factor = a *. { y -. y_hat }
    pairs
    |> zlist.map(fn(t) {
      let #(wi, xi) = t
      wi +. common_factor *. xi
    })
    |> zlist.realize
  })
}

fn iterate_loop(
  ws: ZList(Float),
  xs: ZList(ZList(Float)),
  ys: ZList(Float),
  a: Float,
  err_thres: Float,
  countdown: Int,
) -> ZList(Float) {
  case countdown {
    0 -> ws
    _ -> {
      let new_ws = updated_weights(ws, xs, ys, a)
      let mean_abs_err =
        xs
        |> zlist.map(fn(x) { geometry.dot_product(new_ws, x) })
        |> statistics.mean_absolute_error(ys)
      case mean_abs_err <. err_thres {
        True -> new_ws
        False -> iterate_loop(new_ws, xs, ys, a, err_thres, countdown - 1)
      }
    }
  }
}

pub fn iterate(
  ws: ZList(Float),
  xs: ZList(ZList(Float)),
  ys: ZList(Float),
  a: Float,
  err_thres: Float,
  countdown: Int,
) -> ZList(Float) {
  let realized_xs = ut_zlist.realize_lists(xs)
  let realized_ys = zlist.realize(ys)
  iterate_loop(ws, realized_xs, realized_ys, a, err_thres, countdown)
}

pub fn classifier(
  dataset: ZList(#(ZList(Float), Bool)),
  learning_rate: Float,
  error_threshold: Float,
  max_iterations: Int,
) -> fn(ZList(Float)) -> Bool {
  let #(xs_temp, bools) = zlist.unzip(dataset)
  let xs_prepended = zlist.map(xs_temp, zlist.cons(_, 1.0))
  let ys =
    zlist.map(bools, fn(b) {
      case b {
        True -> 1.0
        False -> 0.0
      }
    })
  let zeros = zlist.iterate(0.0, fn(_) { 0.0 })
  let weights: ZList(Float) =
    iterate(
      zeros,
      xs_prepended,
      ys,
      learning_rate,
      error_threshold,
      max_iterations,
    )
  fn(xs) {
    let y_hat =
      xs
      |> zlist.cons(1.0)
      |> geometry.dot_product(weights)
    y_hat >=. 0.5
  }
}
