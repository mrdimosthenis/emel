import emel/lazy/math/geometry
import emel/utils/min_sorted_zlist as mszl
import emel/utils/result as ut_res
import emel/utils/zlist as ut_zlist
import gleam/int
import gleam/pair
import gleam_zlists.{type ZList} as zlist

pub fn k_nearest_neighbors(
  dataset: ZList(#(ZList(Float), a)),
  item: ZList(Float),
  k: Int,
) -> ZList(#(ZList(Float), a)) {
  let realized_item = zlist.realize(item)
  dataset
  |> zlist.reduce(mszl.new(k), fn(el, acc) {
    let weight =
      el
      |> pair.first
      |> geometry.euclidean_distance(realized_item)
    mszl.updated(acc, #(el, weight))
  })
  |> mszl.extract
}

pub fn classifier(
  dataset: ZList(#(ZList(Float), String)),
  k: Int,
) -> fn(ZList(Float)) -> String {
  let realized_dataset = zlist.realize(dataset)
  fn(xs) {
    realized_dataset
    |> k_nearest_neighbors(xs, k)
    |> zlist.map(pair.second)
    |> ut_zlist.freqs_with_size
    |> pair.first
    |> zlist.map(pair.map_second(_, int.to_float))
    |> ut_zlist.max_by(pair.second)
    |> ut_res.unsafe_res
    |> pair.first
  }
}

pub fn predictor(
  dataset: ZList(#(ZList(Float), Float)),
  k: Int,
) -> fn(ZList(Float)) -> Float {
  let realized_dataset = zlist.realize(dataset)
  fn(xs) {
    realized_dataset
    |> k_nearest_neighbors(xs, k)
    |> zlist.map(pair.second)
    |> ut_zlist.avg
    |> ut_res.unsafe_res
  }
}
