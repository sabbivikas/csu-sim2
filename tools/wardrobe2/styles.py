"""Pattern inventory. Existing save IDs name their closest contemporary cut."""
INVENTORY = {
 'top': {
 'hoodie':'Drop-shoulder hoodie','sweater':'Oversized rib crew','quarterzip':'Quarter-zip knit','fleece':'Sherpa zip jacket','puffer':'Cropped channel puffer','longpuffer':'Long quilted puffer','jacket':'Flight bomber','varsity':'Two-tone varsity','shirt':'Cotton overshirt','flannel':'Brushed plaid flannel','tee':'Boxy cotton tee','graphic':'Lake signal graphic tee','coat':'Hooded parka','longcoat':'Long wool coat','slip':'Layered bias slip','kurta':'Side-slit kurta','kameez':'Long kameez','sari':'Draped sari and blouse','dashiki':'Embroidered dashiki','aodai':'Áo dài','jeogori':'Tie-front jeogori','thobe':'Stand-collar thobe','gown':'Academic gown','blazer':'Single-button blazer','polo':'Piqué work polo'},
 'bottom':{'trousers':'Straight denim','baggy':'Stacked baggy jeans','wide':'Wide-leg denim','cargo':'Bellows cargo','jogger':'Fleece joggers','legging':'High-rise leggings','track':'Piped track pants','shorts':'Longline shorts','skirt':'Pleated mini','midi':'Bias midi','salwar':'Pleated salwar','chima':'Chima'},
 'shoes':{'sneakers':'Chunky panel trainers','runner':'Retro mesh runners','hightops':'Canvas high-tops','boots':'Lug-sole boots','platform':'Platform ankle boots','slides':'Slides with rib socks','loafers':'Leather loafers'},
 'hat':{'cap':'Soft baseball cap','bucket':'Bucket hat','beanie':'Fisher rib beanie','turban':'Dastaar','hijab':'Hijab','hijabwrap':'Wrapped hijab','sporthijab':'Sport hijab','niqab':'Niqab','patka':'Patka','kippah':'Kippah','headscarf':'Tied headscarf','gradcap':'Mortarboard'},
 'hair':dict(pair.split(':') for pair in ('short:Textured crop|crop:Choppy fringe|long:Long layers|pony:High ponytail|buzz:Buzz cut|designbuzz:Etched buzz|wavy:Loose waves|curly:Soft curls|coily:Coily crown|fade:Low taper|bob:Blunt bob|bun:Slick bun|braids:Braids|locs:Locs|afro:Afro|boxbraids:Box braids|cornrows:Cornrows|twists:Twists|taper:Taper with curls|waves:Short waves|undercut:Undercut|pixie:Pixie|topknot:Man bun|curtain:Curtain bangs|wolf:Wolf cut|mullet:Modern mullet|flow:Middle-part flow|space:Space buns|butterfly:Butterfly layers|knotless:Knotless braids|tips:Bleached tips').split('|')),
 'bag':{'backpack':'Daypack','sling':'Chest sling','crossbody':'Crossbody satchel','tote':'Canvas tote'},
 'audio':{'headphones':'Padded over-ears','earbuds':'Earbuds'},
 'neckwear':{'chain':'Oval-link chain','keffiyeh':'Folded keffiyeh'},
 'wrist':{'rings':'Stacked rings'}, 'hatclip':{'claw':'Claw clip'}
}
INVENTORY.update({
 'gloves':{'mittens':'Rib-cuff mittens'},'hearing':{'pair':'Behind-ear hearing aids'},
 'earring':{'studs':'Stud earrings'},'nose':{'nosering':'Nose hoop'},'forehead':{'bindi':'Bindi'},
 'glasses':{'frames':'Soft-square frames','shades':'Tinted oval sunglasses'},'lanyard':{'yes':'Woven ID lanyard'},
 'scarf':{'yes':'Fringed scarf'},'facialHair':{'beard':'Short beard','moustache':'Moustache','stubble':'Stubble','goatee':'Goatee','chevron':'Chevron moustache','pencil':'Pencil moustache','fullbeard':'Full beard'}
})
INVENTORY['wrist'].update({'watch':'Field watch','bangle':'Bangle'})
