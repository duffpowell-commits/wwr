extends RefCounted
## Weighted routes. Minutes describe the trip, not a countdown in real time.
const NAMES := ["Dispatch","Fish sheds","Clinic","Red steps","Pier 6","Ferry gate"]
const LINKS := [{1:3,2:3},{0:3,2:2,3:3},{0:3,1:2,4:2},{1:3,4:4,5:2},{2:2,3:4,5:2},{3:2,4:2}]
const TRIPS := [
	{"stops":[3,5],"limit":10,"tasks":["Collect the fries","Deliver without ringing"],"beats":["The cook puts the fries in a cup. ‘So you can tell her they're upright.’","A porch light flashes twice. The doorbell has a tiny sleeping bag taped over it."]},
	{"stops":[4,3],"limit":10,"tasks":["Pick up the fare","Pull over by the steps"],"beats":["Four adults, one car seat, zero children. ‘It's for the trophy,’ says the fare.","The fare gives your parallel parking two stars. He wants to rate your footwork next."]},
	{"stops":[1,5,4],"limit":12,"tasks":["Load the soup","Drop off two bowls","Return the empty jars"],"beats":["The cook tied each lid down with twine. ‘The last guy drove like a blender.’","The night crew shares one table. They insist you take the clean jars back.","Five singles under the last jar. The memo reads: FOR YOUR KID. NOT THE APP."]}
]

static func start(index: int, option: int) -> Dictionary:
	return {"index":index,"option":option,"at":0,"minutes":0,"step":0,"active":true,"log":"The meter is running. Only travel spends minutes."}

static func route(job: Dictionary) -> Array:
	return TRIPS[job.index].stops

static func finished(job: Dictionary) -> bool:
	return job.step >= route(job).size()

static func cost(job: Dictionary, destination: int) -> int:
	var normal := int(LINKS[job.at].get(destination,0))
	if normal == 0: return 0
	if job.option == 1 and 1 in [job.at,destination]: return normal+1
	return normal

static func travel(job: Dictionary, destination: int) -> bool:
	var minutes := cost(job,destination)
	if minutes == 0 or finished(job): return false
	job.minutes += minutes
	job.at = destination
	job.log = "Arrived at "+NAMES[destination]+"."
	return true

static func close_stop(job: Dictionary) -> bool:
	if finished(job) or job.at != route(job)[job.step]: return false
	job.log = TRIPS[job.index].beats[job.step]
	job.step += 1
	return true

static func bonus(job: Dictionary) -> int:
	return 5 if finished(job) and job.minutes <= TRIPS[job.index].limit else 0
