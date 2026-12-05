# Wheelchair movement plan

The current avatar stands on a walking capsule. Its controller automatically steps over ledges, jumps, rides stairs and switches to bicycle or seated animations. A chair-shaped accessory would leave those movements and collisions intact. This branch keeps wheelchair selection pending a playable movement mode.

1. Build a seated avatar and chair with independent wheel rotation, reachable hand rims, a push and recovery cycle, braking and turning in place. Reuse the wardrobe preview and check skirts, coats, bags and hands at the seat, wheels and footplates.
2. Give the controller a seated camera, chair footprint, turning clearance and slope limits. Preserve momentum on ramps and reject unsupported curbs. Add accessible alternatives for stairs and interactions anchored at standing height.
3. Audit the paths from the main lawn to the Rec Center, Student Center, classrooms and residences using actual doorway widths, elevators, ramp grades and thresholds. Record unreachable destinations so this mode never promises access to a blocked route.
4. Persist mobility independently from clothing. Replicate it with a versioned appearance and motion field, including wheel phase and chair orientation. Restore the chair after door transitions, reconnects and account recovery.
5. Verify the route set with keyboard and touch, near and far peers, save and reload, and a seated outfit fitting sheet. Invite wheelchair users familiar with campus to test the routes and identify barriers the scripted checks miss.
