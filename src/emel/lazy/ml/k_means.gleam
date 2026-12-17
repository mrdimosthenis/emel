import emel/lazy/math/geometry
import emel/utils/result as ut_res
import emel/utils/zlist as ut_zlist
import gleam/pair
import gleam/set.{type Set}
import gleam_zlists.{type ZList} as zlist

fn point_groups(
  points: ZList(ZList(Float)),
  centroids: ZList(ZList(Float)),
) -> ZList(#(ZList(Float), ZList(ZList(Float)))) {
  let realized_centroids = ut_zlist.realize_lists(centroids)
  points
  |> ut_zlist.group_by(fn(x) {
    x
    |> geometry.nearest_neighbor(realized_centroids)
    |> zlist.to_list
  })
  |> zlist.map(pair.map_first(_, zlist.of_list))
}

fn eager_set(centroids: ZList(ZList(Float))) -> Set(List(Float)) {
  centroids
  |> ut_zlist.to_list_of_lists
  |> set.from_list
}

fn iterate(
  temp_clusters: ZList(#(ZList(Float), ZList(ZList(Float)))),
) -> ZList(#(ZList(Float), ZList(ZList(Float)))) {
  let #(centroids, groups) = zlist.unzip(temp_clusters)
  let realized_centroids = ut_zlist.realize_lists(centroids)
  let realized_groups = ut_zlist.realize_lists(groups)
  let centroid_eager_set = eager_set(realized_centroids)
  let new_centroids =
    zlist.map(realized_groups, geometry.centroid)
    |> ut_zlist.realize_lists
  let new_centroid_eager_set = eager_set(new_centroids)
  case centroid_eager_set == new_centroid_eager_set {
    True -> zlist.zip(realized_centroids, realized_groups) |> zlist.realize
    False ->
      realized_groups
      |> zlist.concat
      |> point_groups(new_centroids)
      |> iterate
  }
}

pub fn centroids_with_clusters(
  points: ZList(ZList(Float)),
  k: Int,
  seed: Int,
) -> ZList(#(ZList(Float), ZList(ZList(Float)))) {
  let realized_points = ut_zlist.realize_lists(points)
  let centroids =
    realized_points
    |> ut_zlist.uniq
    |> ut_zlist.shuffle(seed)
    |> zlist.take(k)
  realized_points
  |> point_groups(centroids)
  |> iterate
}

pub fn clusters(
  points: ZList(ZList(Float)),
  k: Int,
  seed: Int,
) -> ZList(ZList(ZList(Float))) {
  centroids_with_clusters(points, k, seed)
  |> zlist.map(pair.second)
}

pub fn classifier(
  dataset: ZList(ZList(Float)),
  k: Int,
  seed: Int,
) -> fn(ZList(Float)) -> Int {
  let centroids: ZList(ZList(Float)) =
    dataset
    |> centroids_with_clusters(k, seed)
    |> zlist.map(pair.first)
    |> ut_zlist.realize_lists
  fn(xs) {
    zlist.indices()
    |> zlist.zip(centroids)
    |> ut_zlist.min_by(fn(t) {
      t
      |> pair.second
      |> geometry.euclidean_distance(xs)
    })
    |> ut_res.unsafe_res
    |> pair.first
  }
}
